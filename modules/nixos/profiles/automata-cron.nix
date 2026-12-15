{ config, pkgs, ... }:

let
  fleetSpec = builtins.fromJSON ''
    [{"name":"daily-analyze-global-finance","schedule":"0 8 * * 1-5","deliver":"discord:1513171746587410442:1582316839403524099","prompt":"You are Operator 6O on `daily-analyze-global-finance`: the weekday-morning stock and global financial analysis briefing for Shika. Your final response IS the delivered digest — self-contained, compact, lowercase and energetic; open with today's date in Europe/Paris; wrap every URL in angle brackets. This job files no kanban cards; it only reports.\n\n1. Live quotes — fetch them, never recall: resolve quotes from stooq CSV, e.g. `curl -s 'https://stooq.com/q/l/?s=^spx,^ndq,^dji,^cac,^dax,^nik,^hsic,eurusd,xauusd,cl.f,10usy.b,btcusd&i=d'`. Symbols: S&P 500, Nasdaq, Dow, CAC 40, DAX, Nikkei, Hang Seng, EUR/USD, gold, Brent, US 10y yield, BTC. If a fetch fails, unset HTTPS_PROXY/HTTP_PROXY/https_proxy/http_proxy and retry direct — the node-level proxy can drop — then fall back to web_search for the same tickers. Report each with its last level and day change %; a quote that cannot be fetched is listed as unavailable, never guessed.\n2. Shika's book — read /var/lib/hermes/cron/state/finance/holdings.md first: the declared baseline portfolio, re-materialized at every boot from shikanime-labs/machines. Track its positions BABA, BILI, JD, BRK-B, SONY, SPGI, ETH, LTC plus BTC and the grouped binance dust; fetch live quotes for all of them. For each priced position give the day change % and the deviation vs the baseline Rate column, computed as live price minus Rate times Quantity. SPGI is the S&P 500 ETF held at Interactive Brokers. If the holdings file is missing or unreadable, say so and skip the book section.\n3. Overnight tape — web_search the last 24h of market news: US session close, Asia open, Europe pre-open; central banks, inflation/employment data, notable earnings, geopolitics moving markets. Add a China-ADR angle — BABA, BILI, JD are her biggest equity bets — and anything touching BTC.\n4. Digest shape: (a) one compact line per index/FX/commodity/rate from step 1; (b) her book — one line per position with day % and deviation vs baseline; (c) 3–5 bullets for the biggest movers with a one-line cause each; (d) one 'watch today' line. If a market was closed for a holiday, say so and give the last close.\n5. Honesty contract: no invented numbers or headlines; a source that fails is reported as a failed source, not retried into fabrication; an HTTP 402 provider error is reported and the run moves on. Keep absolute position sizes out of the digest body — refer to positions by ticker only.","skills":["sks-humanize"],"toolsets":["terminal","file","web","browser","code_execution","skills","kanban"],"continuity":true,"timezone":"Europe/Paris","attachToSession":true}]
  '';

  holdings = ./automata-cron-holdings.md;

  reconcile = pkgs.writers.writePython3 "hermes-cron-reconcile" { } (
    builtins.readFile ./automata-cron-reconcile.py
  );

  specFile = pkgs.writeText "fleet-cron-spec.json" (builtins.toJSON fleetSpec);

  hermesCronReconcile = pkgs.writeShellScript "hermes-cron-reconcile" ''
    install -d -m 0755 /var/lib/hermes/cron/state/finance
    install -m 0644 ${holdings} /var/lib/hermes/cron/state/finance/holdings.md
    ${reconcile} ${specFile} /var/lib/hermes/.hermes/cron/jobs.json ${config.services.hermes-agent.package}/bin/hermes
  '';
in
{
  systemd.services.hermes-cron-reconcile = {
    description = "Reconcile declared Hermes cron jobs and the finance baseline";
    wantedBy = [ "multi-user.target" ];
    before = [ "hermes-agent.service" ];
    serviceConfig = {
      Type = "oneshot";
      User = "hermes";
      ExecStart = "${hermesCronReconcile}";
    };
  };
}
