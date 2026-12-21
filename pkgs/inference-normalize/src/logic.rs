//! Request and response rewriting without proxy-wasm host calls, so the logic runs in plain `cargo test`.

use serde::Deserialize;
use serde_json::Value;

// Fields reasoning models echo on assistant messages and strict OpenAI-compatible
// upstreams reject as unknown, DeepSeek-style reasoning_content and gpt-oss reasoning.
const REASONING_KEYS: [&str; 3] = ["reasoning_content", "reasoning", "reasoning_details"];

// Provider-specific out-of-credit phrases, matched case-insensitively in error bodies.
const CREDIT_SIGNATURES: [&str; 4] = [
    "exhausted credit",
    "insufficient balance",
    "prepayment credits are depleted",
    "resource package",
];

/// The `spec.wasm[].config` of the EnvoyExtensionPolicy.
#[derive(Debug, Default, Deserialize, PartialEq, Eq)]
pub struct Config {
    /// Providers whose chains reach strict schema upstreams, as model prefixes.
    pub prefixes: Vec<String>,
}

/// Returns the rewritten body, or None when the request is out of scope, already clean or unparsable.
pub fn strip(body: &[u8], prefixes: &[String]) -> Option<Vec<u8>> {
    let mut request: Value = serde_json::from_slice(body).ok()?;
    let model = request.get("model")?.as_str()?;
    if !scoped(model, prefixes) || !remove_reasoning(&mut request) {
        return None;
    }
    serde_json::to_vec(&request).ok()
}

/// True when an error body reads like a provider that ran out of credit.
pub fn credit_exhausted(body: &[u8]) -> bool {
    let text = String::from_utf8_lossy(body).to_ascii_lowercase();
    CREDIT_SIGNATURES
        .iter()
        .any(|signature| text.contains(signature))
}

fn scoped(model: &str, prefixes: &[String]) -> bool {
    prefixes
        .iter()
        .any(|prefix| model.starts_with(prefix.as_str()))
}

/// Removes every reasoning key from the objects of `value`; true when something was removed.
fn remove_reasoning(value: &mut Value) -> bool {
    match value {
        Value::Object(map) => {
            let mut dirty = false;
            for key in REASONING_KEYS {
                dirty |= map.remove(key).is_some();
            }
            for value in map.values_mut() {
                dirty |= remove_reasoning(value);
            }
            dirty
        }
        Value::Array(items) => {
            let mut dirty = false;
            for item in items {
                dirty |= remove_reasoning(item);
            }
            dirty
        }
        _ => false,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    fn prefixes() -> Vec<String> {
        ["albert/", "deepseek/", "openai/", "shikanime/", "z-ai/"]
            .map(String::from)
            .to_vec()
    }

    #[test]
    fn strips_reasoning_from_every_object_of_a_scoped_model() {
        let body = serde_json::to_vec(&json!({
            "model": "deepseek/deepseek-chat",
            "reasoning_effort": "high",
            "messages": [
                {"role": "assistant", "content": "ok", "reasoning_content": "trace", "reasoning": {"x": 1}},
                {"role": "tool", "content": [{"type": "text", "text": "t", "reasoning_details": [1]}]}
            ]
        }))
        .unwrap();

        let out = strip(&body, &prefixes()).unwrap();

        assert_eq!(
            serde_json::from_slice::<Value>(&out).unwrap(),
            json!({
                "model": "deepseek/deepseek-chat",
                "reasoning_effort": "high",
                "messages": [
                    {"role": "assistant", "content": "ok"},
                    {"role": "tool", "content": [{"type": "text", "text": "t"}]}
                ]
            })
        );
    }

    #[test]
    fn leaves_out_of_scope_and_clean_requests_untouched() {
        let replayed = serde_json::to_vec(&json!({
            "model": "anthropic/claude",
            "messages": [{"role": "assistant", "reasoning_content": "t"}]
        }))
        .unwrap();
        assert_eq!(strip(&replayed, &prefixes()), None);

        let clean = serde_json::to_vec(&json!({"model": "openai/gpt-4o", "messages": []})).unwrap();
        assert_eq!(strip(&clean, &prefixes()), None);
    }

    #[test]
    fn malformed_bodies_are_left_alone() {
        assert_eq!(strip(b"not json", &prefixes()), None);
        assert_eq!(strip(b"{}", &prefixes()), None);
        assert_eq!(strip(br#"{"model": 42}"#, &prefixes()), None);
    }

    #[test]
    fn recognizes_out_of_credit_errors_case_insensitively() {
        assert!(credit_exhausted(
            br#"{"error":{"message":"Insufficient Balance: please top up"}}"#
        ));
        assert!(credit_exhausted(b"prepayment credits are depleted"));
        assert!(!credit_exhausted(
            br#"{"error":{"message":"model not found"}}"#
        ));
    }

    #[test]
    fn config_is_strongly_typed() {
        let config: Config = serde_json::from_str(r#"{"prefixes": ["deepseek/"]}"#).unwrap();
        assert_eq!(config.prefixes, ["deepseek/"]);
        assert!(serde_json::from_str::<Config>(r#"{"prefixes": "deepseek/"}"#).is_err());
    }
}
