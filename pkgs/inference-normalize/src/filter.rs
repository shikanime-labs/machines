use log::warn;
use proxy_wasm::traits::*;
use proxy_wasm::types::*;

use crate::logic;

proxy_wasm::main! {{
    proxy_wasm::set_log_level(LogLevel::Warn);
    proxy_wasm::set_root_context(|_| -> Box<dyn RootContext> { Box::new(Root::default()) });
}}

#[derive(Default)]
struct Root {
    prefixes: Vec<String>,
}

impl Context for Root {}

impl RootContext for Root {
    fn get_type(&self) -> Option<ContextType> {
        Some(ContextType::HttpContext)
    }

    fn on_configure(&mut self, _: usize) -> bool {
        // shortcut: an invalid config leaves a no-op filter rather than failing the gateway, so warn and idle.
        match self
            .get_plugin_configuration()
            .map(|raw| serde_json::from_slice::<logic::Config>(&raw))
        {
            Some(Ok(config)) => self.prefixes = config.prefixes,
            Some(Err(error)) => warn!("invalid config, filter idle: {error}"),
            None => {}
        }
        true
    }

    fn create_http_context(&self, _: u32) -> Option<Box<dyn HttpContext>> {
        Some(Box::new(Stream {
            prefixes: self.prefixes.clone(),
            ..Default::default()
        }))
    }
}

#[derive(Default)]
struct Stream {
    prefixes: Vec<String>,
    /// The request targets /v1/chat/completions, so its body may carry replayed reasoning.
    chat: bool,
    /// The request targets /v1/, so its error responses may carry an out-of-credit body.
    v1: bool,
    /// The response is an error whose headers are held until its body is read.
    credit: bool,
}

impl Context for Stream {}

impl HttpContext for Stream {
    fn on_http_request_headers(&mut self, _: usize, _: bool) -> Action {
        let path = self.get_http_request_header(":path").unwrap_or_default();
        self.chat = path.contains("/v1/chat/completions");
        self.v1 = path.contains("/v1/");
        // Headers freeze once this returns, so the stale length goes now and Envoy re-frames the body.
        if self.chat {
            self.set_http_request_header("content-length", None);
        }
        Action::Continue
    }

    fn on_http_request_body(&mut self, body_size: usize, end_of_stream: bool) -> Action {
        if !self.chat {
            return Action::Continue;
        }
        if !end_of_stream {
            // The host buffers the body and calls back with all of it once complete.
            return Action::Pause;
        }
        let Some(body) = self.get_http_request_body(0, body_size) else {
            return Action::Continue;
        };
        if let Some(out) = logic::strip(&body, &self.prefixes) {
            // body_size is the old span being replaced; the new length is whatever out holds.
            self.set_http_request_body(0, body_size, &out);
        }
        Action::Continue
    }

    fn on_http_response_headers(&mut self, _: usize, end_of_stream: bool) -> Action {
        let status = self
            .get_http_response_header(":status")
            .and_then(|status| status.parse::<u16>().ok())
            .unwrap_or(200);
        // Hold every error body once, because :status can only be edited while the headers are held.
        self.credit = self.v1 && !end_of_stream && status >= 400 && status != 402;
        if self.credit {
            Action::Pause
        } else {
            Action::Continue
        }
    }

    fn on_http_response_body(&mut self, body_size: usize, end_of_stream: bool) -> Action {
        if !self.credit {
            // Success streams pass straight through, so token streaming keeps flowing.
            return Action::Continue;
        }
        if !end_of_stream {
            return Action::Pause;
        }
        if let Some(body) = self.get_http_response_body(0, body_size) {
            if logic::credit_exhausted(&body) {
                // The retry policy fails over on 402, the one code every provider agrees on.
                self.set_http_response_header(":status", Some("402"));
            }
        }
        // The deferred continue runs after this callback, so the held headers and body leave together.
        self.resume_http_response();
        Action::Continue
    }
}
