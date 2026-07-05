# Gold SD First Candle Growth Income EA

Gold-only MT5 Expert Advisor for demo, backtesting, and forward testing. It combines Supply and Demand zones with a First Candle Rule session filter, using conservative defaults for a small demo account.

## Purpose

This EA is designed for XAUUSD / Gold testing. It prioritizes capital protection, controlled growth, and clear on-chart status before trade frequency.

It is not financial advice and should be tested on demo first.

## Main File

Copy this file into your MT5 data folder:

```text
MQL5/Experts/Gold_SD_FirstCandle_GrowthIncome_EA.mq5
```

Then compile it in MetaEditor.

## Strategy Summary

The EA looks for:

1. Valid H1 Supply or Demand zones.
2. H1/H4 EMA trend alignment.
3. London or New York First Candle direction.
4. M5/M15 confirmation candle.
5. Acceptable spread, volatility, session, cooldown, and drawdown conditions.

The First Candle Rule is a filter, not a standalone entry signal.

## Default Symbol

```text
TradeSymbol = XAUUSD.a
```

If your broker uses another Gold symbol, change it to:

```text
XAUUSD
```

The EA rejects non-Gold symbols.

## First Candle Defaults

```text
UseFirstCandleFilter = true
FirstCandleTimeframe = PERIOD_M15
UseLondonFirstCandle = true
UseNewYorkFirstCandle = true
AllowTradeOnlyInFirstCandleDirection = true
SkipIfFirstCandleTooLarge = true
SkipIfFirstCandleNeutral = true
FirstCandleMinBodyPercent = 50.0
FirstCandleMinRangeATR = 0.40
FirstCandleMaxRangeATR = 1.80
```

If the first M15 candle of London or New York is bullish, the EA only allows demand-zone BUY setups. If it is bearish, the EA only allows supply-zone SELL setups. Neutral, very quiet, or oversized first candles block that session.

## Conservative Risk Defaults

```text
StartingCapitalReference = 1000
RiskPercentPerTrade = 0.50
MaxRiskPercentPerTrade = 1.00
MaxOpenTrades = 1
MaxTradesPerDay = 2
MaxConsecutiveLossesPerDay = 2
DailyLossLimitPercent = 2.00
WeeklyLossLimitPercent = 5.00
MaxEquityDrawdownPercent = 10.00
DailyProfitTargetPercent = 1.50
WeeklyProfitTargetPercent = 5.00
```

The EA never forces broker minimum lot if that would exceed the allowed risk.

## Session Defaults

The EA uses broker server time, not local computer time.

```text
UseSessionFilter = true
TradeStartHour = 7
TradeEndHour = 22
LondonStartHour = 7
LondonEndHour = 16
NewYorkStartHour = 13
NewYorkEndHour = 22
AvoidRollover = true
AvoidRolloverStartHour = 23
AvoidRolloverEndHour = 1
```

Adjust these hours according to your broker Market Watch time.

## Dashboard

The chart dashboard shows:

- EA ON/OFF state
- Current action
- First Candle status
- Symbol and bias
- Active supply and demand zones
- Spread
- Daily and weekly P/L
- Drawdown
- Trades today
- Consecutive losses
- Last setup
- Last skip reason
- Last trade management action

## Logs

When enabled, CSV logs are written under:

```text
MQL5/Files/Gold_SD_FirstCandle_GrowthIncome_EA/
```

Files:

```text
trade_log.csv
zone_log.csv
guardrail_log.csv
```

## Installation

1. Open MT5.
2. Go to `File > Open Data Folder`.
3. Copy `MQL5/Experts/Gold_SD_FirstCandle_GrowthIncome_EA.mq5` into `MQL5/Experts`.
4. Open MetaEditor.
5. Compile the EA.
6. Attach it to a Gold chart.
7. Confirm the chart symbol matches `TradeSymbol`.
8. Enable Algo Trading.
9. Use a demo account first.

## Testing Notes

Good first checks:

- Confirm the dashboard is visible.
- Confirm the EA is not blocked by symbol mismatch.
- Confirm broker server time matches your session inputs.
- Watch the Experts tab for skipped-trade reasons.
- Expect the EA to say "no" often. The filters are intentionally strict.

## Current Version

```text
1.0.0
```

