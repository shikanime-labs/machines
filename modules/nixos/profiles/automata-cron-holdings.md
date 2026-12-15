# Shika holdings baseline

Parsed from the Holding.pdf portfolio export received 2026-12-15, page 5,
the latest snapshot. Pages 1 to 4 of that export are older yearly snapshots
whose positions were since closed: GOOGL, BIDU, MSFT and smaller BABA, JD
and BILI rows. Pages 6 and 7 are per-year history.

Capital equals Rate times Quantity on every row, so Rate is the unit price
at export time, entry-or-snapshot ambiguous. Deviation vs Rate measured by
the daily brief is a deviation-from-export measure, not verified profit.

Platforms: Société Générale SA holds the FR savings, PEA and life insurance
books; Revolut holds stocks, crypto and the FX vault; Binance holds the CY
alts; Interactive Brokers holds US and UK positions; BNP Paribas holds the
FCPE funds; the corporate account is Shikanime Studio.

## Equities

| Symbol | Name | Qty | Rate | Capital | Account |
|--------|------|-----|------|---------|---------|
| BABA | Alibaba Group Holding | 118.29 | 85.35 | 10,096.05 | Revolut |
| BILI | Bilibili | 510.77 | 12.93 | 6,604.26 | Revolut |
| JD | JD.com | 107.88 | 26.80 | 2,891.18 | Revolut |
| BRK.B | Berkshire Hathaway | 5 | 561.38 | 2,806.90 | Revolut |
| SONY | Sony Group Corp | 3 | 25.64 | 76.92 | Revolut |
| SPGI | S&P 500 ETF | 7.1305 | 446.66 | 3,184.91 | Interactive Brokers |
| 700.HK | Tencent Holdings | 100 | n/a | n/a | Interactive Brokers |
| MSFT | Microsoft | 0 | 428.19 | 0 | closed out |
| GOOGL | Alphabet Class A | 0 | 266.59 | 0 | closed out |

## Crypto

| Symbol | Qty | Capital | Note |
|--------|-----|---------|------|
| BTC | 0.07025221 | 3,100.51 | Binance 0.05716613 plus Revolut 0.01308608 |
| ETH | 1.01092897 | 1,378.61 | Binance |
| ETHW | 0.4026175 | 549.05 | Binance |
| LTC | 2.37879703 | 92.13 | Binance |
| CRV | 202.922603 | 23.67 | Binance |
| dust | — | under 100 each | XRP, BNB, ZIL, ATOM, SXP, SUSHI, SKL, XLM, ENS, DIA |

## Metals

XAU 1 oz London Gold and XAG 74 oz London Silver at Interactive Brokers,
priced n/a in the export. XPD palladium 0.017007 at Revolut, capital 15.02.

## EUR cash and funds

Société Générale unless noted:

- Flexible Cash Funds, Revolut: 44,693.50
- Livret A: 25,943.64
- Private Debt: 13,172.92 plus 2,993.02
- PEA Account ETF: 13,847.58, plus PEA Cash 1,210.84
- Life Insurance ETF: 13,778.30
- LDD: 12,892.26
- Flexible Account USD, Revolut: 11,937.82
- Corporate Shikanime Studio: 7,248.17
- FCPE BNP Paribas: Multipar Actions Europe Bas Carbone 4,094.55, Multipar Solidaire 4,094.55
- misc small accounts across Revolut, IB and SG: dust

## Baseline contract

This file is the canonical baseline, declared in shikanime-labs/machines
and re-materialized to /var/lib/hermes/cron/state/finance/holdings.md at
every boot. The daily brief compares live prices against the Rate column
here. A fresher portfolio export updates this file through a machines PR,
never by hand-editing the materialized copy.