# MT5 Setup Guide

## Recommended First Demo Setup

Use the defaults first. The EA was prepared so you do not need to save a separate settings file for the first test.

Recommended chart:

```text
Symbol: XAUUSD.a or your broker's Gold symbol
Chart timeframe: M15 or H1
EA TradeSymbol: XAUUSD.a by default
```

## Broker Time

All session inputs use broker server time from MT5, not Melbourne/local time.

If Market Watch shows broker time near rollover, the EA may correctly block trading because:

```text
AvoidRolloverStartHour = 23
AvoidRolloverEndHour = 1
```

## Compile

1. Open `Gold_SD_FirstCandle_GrowthIncome_EA.mq5` in MetaEditor.
2. Press `Compile`.
3. Fix any broker/build-specific warnings if needed before VPS deployment.

## VPS Checklist

- Algo Trading is enabled.
- EA smiley/permission state is active.
- Correct Gold symbol is selected.
- Dashboard appears on the chart.
- Experts tab shows status messages.
- Spread is not above the configured limit.
- Session hours match broker Market Watch time.

