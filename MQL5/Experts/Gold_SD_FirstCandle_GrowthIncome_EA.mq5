//+------------------------------------------------------------------+
//| Gold_SD_FirstCandle_GrowthIncome_EA.mq5                          |
//| Gold-only Supply/Demand plus First Candle Rule EA for MT5.        |
//+------------------------------------------------------------------+
#property strict
#property version   "1.00"
#property description "Gold-only Supply and Demand EA with First Candle session filter, conservative defaults, guardrails, logs, and talkative chart status."

#include <Trade/Trade.mqh>

//--- Project and symbol
input string          TradeSymbol                    = "XAUUSD.a";    // Default broker suffix; change to XAUUSD if needed
input long            MagicNumber                    = 26070502;
input double          StartingCapitalReference       = 1000.0;
input bool            ManualResetDrawdownLock        = false;          // Set true once, reload EA, then set false again

//--- Timeframes
input ENUM_TIMEFRAMES ZoneTimeframe                  = PERIOD_H1;
input ENUM_TIMEFRAMES EntryTimeframe                 = PERIOD_M15;
input bool            UseConfirmationTimeframe       = true;
input ENUM_TIMEFRAMES ConfirmationTimeframe          = PERIOD_M5;

//--- Supply and demand zone detection defaults
input int             ZoneLookbackBars               = 300;
input int             BaseMinCandles                 = 1;
input int             BaseMaxCandles                 = 6;
input double          BaseMaxBodyPercent             = 35.0;
input double          BaseMaxRangeATR                = 0.80;
input double          DepartureATRMultiplier         = 1.50;
input double          MaxZoneWidthATR                = 1.20;
input int             StructureBreakLookback         = 10;
input int             MaxZoneTouches                 = 1;
input int             MinimumZoneScore               = 70;
input int             MaxZonesPerSide                = 8;
input bool            PreferFreshZones               = true;
input bool            AvoidDuplicateEntriesFromSameZone = true;

//--- Higher timeframe bias
input bool            UseTrendFilter                 = true;
input ENUM_TIMEFRAMES BiasTimeframeH1                = PERIOD_H1;
input ENUM_TIMEFRAMES BiasTimeframeH4                = PERIOD_H4;
input int             FastEMA                        = 50;
input int             SlowEMA                        = 200;

//--- Entry logic
input bool            UseConfirmationEntry           = true;
input bool            AllowBlindLimitEntry           = false;
input bool            AllowBuy                       = true;
input bool            AllowSell                      = true;
input double          MaxEntryDistanceFromZoneATR    = 0.50;
input double          PinBarWickToBodyRatio          = 1.20;
input double          StrongClosePercent             = 60.0;

//--- Risk management for a conservative 1000 USD demo account
input double          RiskPercentPerTrade            = 0.50;
input double          MaxRiskPercentPerTrade         = 1.00;
input int             MaxOpenTrades                  = 1;
input int             MaxTradesPerDay                = 2;
input int             MaxConsecutiveLossesPerDay     = 2;
input bool            BlockWhenAnyGoldPositionExists = true;
input double          DailyLossLimitPercent          = 2.00;
input double          WeeklyLossLimitPercent         = 5.00;
input double          MaxEquityDrawdownPercent       = 10.00;
input double          DailyProfitTargetPercent       = 1.50;
input double          WeeklyProfitTargetPercent      = 5.00;
input bool            EnableIncomeProtection         = true;
input bool            StopAfterDailyTarget           = true;
input bool            StopAfterWeeklyTarget          = false;
input bool            GrowthMode                     = true;
input int             CooldownAfterLossMinutes       = 120;
input int             CooldownAfterTradeCloseMinutes = 30;

//--- Stop loss and take profit
input int             ATRPeriod                      = 14;
input double          StopATRBuffer                  = 0.25;
input double          MaxStopDistanceATR             = 2.00;
input double          MinimumRewardRisk              = 2.00;
input double          AggressiveRewardRisk           = 3.00;
input bool            UseOpposingZoneAsTarget        = true;
input bool            UsePartialClose                = true;
input double          TP1_R                          = 1.00;
input double          TP1_ClosePercent               = 50.0;
input bool            MoveSLToBreakevenAfterTP1      = true;
input double          TP2_R                          = 2.00;
input bool            UseRunnerMode                  = false;
input double          RunnerClosePercent             = 20.0;
input bool            UseATRTrailingAfterTP2         = false;
input double          ATRTrailingMultiplier          = 1.50;

//--- Spread, execution, and volatility guardrails
input int             MaxSpreadPoints                = 40;
input int             MaxSlippagePoints              = 30;
input double          MinATRMultiplierForVolatility  = 0.50;
input double          MaxATRMultiplierForVolatility  = 2.50;

//--- Session filter, using broker server time
input bool            UseSessionFilter               = true;
input bool            TradeLondonSession             = true;
input bool            TradeNewYorkSession            = true;
input int             TradeStartHour                 = 7;
input int             TradeEndHour                   = 22;
input int             LondonStartHour                = 7;
input int             LondonEndHour                  = 16;
input int             NewYorkStartHour               = 13;
input int             NewYorkEndHour                 = 22;
input bool            AvoidRollover                  = true;
input int             AvoidRolloverStartHour         = 23;
input int             AvoidRolloverEndHour           = 1;

//--- First Candle Rule filter, using broker server time
input bool            UseFirstCandleFilter           = true;
input ENUM_TIMEFRAMES FirstCandleTimeframe           = PERIOD_M15;
input bool            UseLondonFirstCandle           = true;
input bool            UseNewYorkFirstCandle          = true;
input bool            AllowTradeOnlyInFirstCandleDirection = true;
input bool            SkipIfFirstCandleTooLarge      = true;
input bool            SkipIfFirstCandleNeutral       = true;
input double          FirstCandleMinBodyPercent      = 50.0;
input double          FirstCandleMinRangeATR         = 0.40;
input double          FirstCandleMaxRangeATR         = 1.80;

//--- News filter placeholder
input bool            UseNewsFilter                  = false;
input int             AvoidNewsMinutesBefore         = 30;
input int             AvoidNewsMinutesAfter          = 30;

//--- Dashboard, drawings, and logs
input bool            ShowChartDashboard             = true;
input int             DashboardUpdateSeconds         = 5;
input bool            TalkativeStatus                = true;
input bool            DrawZones                      = true;
input int             ZoneForwardBars                = 120;
input color           DemandZoneColor                = clrSeaGreen;
input color           SupplyZoneColor                = clrTomato;
input bool            WriteCsvLogs                   = true;
input bool            DebugMode                      = true;

const string EA_NAME              = "Gold_SD_FirstCandle_GrowthIncome_EA";
const string DASHBOARD_OBJECT     = "Gold_SD_FirstCandle_GrowthIncome_EA_Dashboard";
const string ZONE_OBJECT_PREFIX   = "Gold_SD_FirstCandle_GrowthIncome_EA_ZONE_";
const string LOG_FOLDER           = "Gold_SD_FirstCandle_GrowthIncome_EA";

struct SupplyDemandZone
{
   bool     isDemand;
   double   low;
   double   high;
   double   proximal;
   double   distal;
   double   departureAtrRatio;
   datetime sourceTime;
   int      touches;
   int      score;
   bool     active;
   string   pattern;
   string   name;
};

CTrade trade;

string   g_symbol = "";
datetime g_lastSignalBarTime = 0;
datetime g_lastZoneBarTime = 0;
datetime g_lastDashboardUpdate = 0;
double   g_peakEquity = 0.0;

int g_zoneAtrHandle = INVALID_HANDLE;
int g_entryAtrHandle = INVALID_HANDLE;
int g_firstCandleAtrHandle = INVALID_HANDLE;
int g_h1FastHandle = INVALID_HANDLE;
int g_h1SlowHandle = INVALID_HANDLE;
int g_h4FastHandle = INVALID_HANDLE;
int g_h4SlowHandle = INVALID_HANDLE;

double g_point = 0.0;
double g_tickSize = 0.0;
double g_tickValue = 0.0;
double g_minLot = 0.0;
double g_maxLot = 0.0;
double g_lotStep = 0.0;
int    g_digits = 0;
int    g_stopLevelPoints = 0;

string g_eaStatus = "Starting";
string g_lastSkipReason = "None yet";
string g_lastSetup = "No setup yet";
string g_lastTradeAction = "No trade action yet";
string g_lastManagementAction = "No management action yet";
string g_lastFirstCandleStatus = "First Candle filter has not checked the session yet";

SupplyDemandZone g_zones[];
string g_tradedZoneKeys[];

//+------------------------------------------------------------------+
//| Expert initialization                                             |
//+------------------------------------------------------------------+
int OnInit()
{
   g_symbol = TradeSymbol;

   if(g_symbol == "")
      g_symbol = _Symbol;

   if(!SymbolSelect(g_symbol, true))
   {
      Print("Initialization failed: cannot select symbol ", g_symbol, ".");
      return INIT_FAILED;
   }

   if(!IsGoldSymbol(g_symbol))
   {
      Print("Initialization failed: ", EA_NAME, " is GOLD only. Current TradeSymbol=", g_symbol, ".");
      return INIT_FAILED;
   }

   if(!ValidateInputs())
      return INIT_PARAMETERS_INCORRECT;

   if(!RefreshSymbolInfo())
      return INIT_FAILED;

   PrepareDrawdownState();

   if(WriteCsvLogs)
      FolderCreate(LOG_FOLDER);

   g_zoneAtrHandle = iATR(g_symbol, ZoneTimeframe, ATRPeriod);
   g_entryAtrHandle = iATR(g_symbol, EntryTimeframe, ATRPeriod);
   g_firstCandleAtrHandle = iATR(g_symbol, FirstCandleTimeframe, ATRPeriod);

   if(g_zoneAtrHandle == INVALID_HANDLE || g_entryAtrHandle == INVALID_HANDLE ||
      g_firstCandleAtrHandle == INVALID_HANDLE)
   {
      Print("Initialization failed: could not create ATR handles. Error=", GetLastError(), ".");
      return INIT_FAILED;
   }

   if(UseTrendFilter)
   {
      g_h1FastHandle = iMA(g_symbol, BiasTimeframeH1, FastEMA, 0, MODE_EMA, PRICE_CLOSE);
      g_h1SlowHandle = iMA(g_symbol, BiasTimeframeH1, SlowEMA, 0, MODE_EMA, PRICE_CLOSE);
      g_h4FastHandle = iMA(g_symbol, BiasTimeframeH4, FastEMA, 0, MODE_EMA, PRICE_CLOSE);
      g_h4SlowHandle = iMA(g_symbol, BiasTimeframeH4, SlowEMA, 0, MODE_EMA, PRICE_CLOSE);

      if(g_h1FastHandle == INVALID_HANDLE || g_h1SlowHandle == INVALID_HANDLE ||
         g_h4FastHandle == INVALID_HANDLE || g_h4SlowHandle == INVALID_HANDLE)
      {
         Print("Initialization failed: could not create EMA handles. Error=", GetLastError(), ".");
         return INIT_FAILED;
      }
   }

   trade.SetExpertMagicNumber((ulong)MagicNumber);
   trade.SetDeviationInPoints(MaxSlippagePoints);
   trade.SetTypeFillingBySymbol(g_symbol);

   SetStatus("Scanning supply and demand zones", "");
   RefreshZones(true);
   UpdateDashboard(true);

   Print(EA_NAME, " initialized on ", g_symbol,
         ". ZoneTF=", EnumToString(ZoneTimeframe),
         ", EntryTF=", EnumToString(EntryTimeframe),
         ", ConfirmationTF=", (UseConfirmationTimeframe ? EnumToString(ConfirmationTimeframe) : "disabled"),
         ", FirstCandleTF=", (UseFirstCandleFilter ? EnumToString(FirstCandleTimeframe) : "disabled"),
         ", Risk=", DoubleToString(EffectiveRiskPercent(), 2), "%",
         ", DailyLossLimit=", DoubleToString(DailyLossLimitPercent, 2), "%",
         ", DailyTarget=", DoubleToString(DailyProfitTargetPercent, 2), "%.");

   LogGuardrail("INIT", "EA initialized with conservative Gold defaults.");
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization                                           |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   if(g_zoneAtrHandle != INVALID_HANDLE)
      IndicatorRelease(g_zoneAtrHandle);

   if(g_entryAtrHandle != INVALID_HANDLE)
      IndicatorRelease(g_entryAtrHandle);

   if(g_firstCandleAtrHandle != INVALID_HANDLE)
      IndicatorRelease(g_firstCandleAtrHandle);

   if(g_h1FastHandle != INVALID_HANDLE)
      IndicatorRelease(g_h1FastHandle);

   if(g_h1SlowHandle != INVALID_HANDLE)
      IndicatorRelease(g_h1SlowHandle);

   if(g_h4FastHandle != INVALID_HANDLE)
      IndicatorRelease(g_h4FastHandle);

   if(g_h4SlowHandle != INVALID_HANDLE)
      IndicatorRelease(g_h4SlowHandle);

   ObjectDelete(0, DASHBOARD_OBJECT);
   ChartRedraw(0);
}

//+------------------------------------------------------------------+
//| Expert tick                                                       |
//+------------------------------------------------------------------+
void OnTick()
{
   if(g_symbol == "")
      return;

   RefreshSymbolInfo();
   UpdatePeakEquity();
   RefreshZones(false);
   ManageOpenPositions();
   UpdateDashboard(false);

   if(!IsNewSignalBar())
      return;

   EvaluateEntry();
}

//+------------------------------------------------------------------+
//| Trade transaction logging                                         |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
{
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD)
      return;

   ulong deal = trans.deal;
   if(deal == 0 || !HistoryDealSelect(deal))
      return;

   if(HistoryDealGetString(deal, DEAL_SYMBOL) != g_symbol)
      return;

   if((long)HistoryDealGetInteger(deal, DEAL_MAGIC) != MagicNumber)
      return;

   ENUM_DEAL_ENTRY entry = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(deal, DEAL_ENTRY);
   if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY)
      return;

   double profit = HistoryDealGetDouble(deal, DEAL_PROFIT) +
                   HistoryDealGetDouble(deal, DEAL_SWAP) +
                   HistoryDealGetDouble(deal, DEAL_COMMISSION);

   g_lastTradeAction = "Trade closed. Deal=" + IntegerToString((long)deal) +
                       ", profit=" + DoubleToString(profit, 2) + ".";
   LogTrade("CLOSED", g_lastTradeAction);
   SetStatus("Trade closed; cooldown rules now apply", g_lastTradeAction);
}

//+------------------------------------------------------------------+
//| Zone building                                                     |
//+------------------------------------------------------------------+
void RefreshZones(const bool force)
{
   datetime currentZoneBar = iTime(g_symbol, ZoneTimeframe, 0);
   if(currentZoneBar <= 0)
      return;

   if(!force && currentZoneBar == g_lastZoneBarTime)
      return;

   g_lastZoneBarTime = currentZoneBar;
   BuildZones();

   if(DrawZones)
      DrawCurrentZones();

   SetStatus("Scanning zones: found " + IntegerToString(ArraySize(g_zones)) + " active zones", "");
}

void BuildZones()
{
   ArrayResize(g_zones, 0);

   int requestedBars = ZoneLookbackBars + BaseMaxCandles + StructureBreakLookback + ATRPeriod + 20;
   MqlRates rates[];
   double atr[];
   ArraySetAsSeries(rates, true);
   ArraySetAsSeries(atr, true);

   int copiedRates = CopyRates(g_symbol, ZoneTimeframe, 0, requestedBars, rates);
   int copiedAtr = CopyBuffer(g_zoneAtrHandle, 0, 0, requestedBars, atr);

   if(copiedRates <= BaseMaxCandles + StructureBreakLookback + 5 || copiedAtr <= 0)
   {
      SetStatus("Waiting for more zone data", "Not enough historical candles or ATR data for zone detection.");
      return;
   }

   int bars = MathMin(copiedRates, copiedAtr);
   int demandCount = 0;
   int supplyCount = 0;
   int lastBaseStart = MathMin(ZoneLookbackBars, bars - BaseMaxCandles - StructureBreakLookback - 2);

   for(int baseStart = 2; baseStart <= lastBaseStart; baseStart++)
   {
      if(demandCount >= MaxZonesPerSide && supplyCount >= MaxZonesPerSide)
         break;

      bool zoneAddedForBase = false;

      for(int baseCount = BaseMinCandles; baseCount <= BaseMaxCandles; baseCount++)
      {
         if(baseStart + baseCount + StructureBreakLookback + 1 >= bars)
            continue;

         SupplyDemandZone zone;

         if(demandCount < MaxZonesPerSide && CreateDemandZone(rates, atr, baseStart, baseCount, zone))
         {
            if(AddZoneIfUnique(zone))
            {
               demandCount++;
               zoneAddedForBase = true;
               LogZone("DEMAND", zone, "New demand zone detected.");
            }
         }

         if(supplyCount < MaxZonesPerSide && CreateSupplyZone(rates, atr, baseStart, baseCount, zone))
         {
            if(AddZoneIfUnique(zone))
            {
               supplyCount++;
               zoneAddedForBase = true;
               LogZone("SUPPLY", zone, "New supply zone detected.");
            }
         }

         if(zoneAddedForBase)
            break;
      }
   }
}

bool CreateDemandZone(MqlRates &rates[], double &atr[], const int baseStart, const int baseCount, SupplyDemandZone &zone)
{
   double baseLow = 0.0;
   double baseHigh = 0.0;
   double baseBodyLow = 0.0;
   double baseBodyHigh = 0.0;

   if(!BaseCandlesAreValid(rates, atr, baseStart, baseCount, baseLow, baseHigh, baseBodyLow, baseBodyHigh))
      return false;

   int departureIndex = baseStart - 1;
   int baseEnd = baseStart + baseCount - 1;
   double departureRange = MathMax(g_point, rates[departureIndex].high - rates[departureIndex].low);
   double departureBody = MathAbs(rates[departureIndex].close - rates[departureIndex].open);
   double departureAtr = MathMax(g_point, atr[departureIndex]);
   double impulse = rates[departureIndex].close - baseLow;
   double departureRatio = impulse / departureAtr;

   if(rates[departureIndex].close <= rates[departureIndex].open)
      return false;

   if(rates[departureIndex].close <= baseHigh)
      return false;

   if(departureBody / departureRange < 0.60)
      return false;

   if(departureRatio < DepartureATRMultiplier)
      return false;

   double structureHigh = HighestHigh(rates, baseEnd + 1, StructureBreakLookback);
   if(rates[departureIndex].close <= structureHigh)
      return false;

   double zoneLow = NormalizePrice(baseLow);
   double zoneHigh = NormalizePrice(baseBodyHigh);

   if(!ZoneWidthAllowed(zoneLow, zoneHigh, atr[baseStart]))
      return false;

   int touches = 0;
   bool invalidated = false;
   CountTouchesAndInvalidation(true, zoneLow, zoneHigh, departureIndex - 1, rates, touches, invalidated);

   if(invalidated)
      return false;

   FillZone(zone,
            true,
            zoneLow,
            zoneHigh,
            rates[baseStart].time,
            touches,
            departureRatio,
            ClassifyDemandPattern(rates, baseEnd + 1, baseLow, baseHigh));

   return true;
}

bool CreateSupplyZone(MqlRates &rates[], double &atr[], const int baseStart, const int baseCount, SupplyDemandZone &zone)
{
   double baseLow = 0.0;
   double baseHigh = 0.0;
   double baseBodyLow = 0.0;
   double baseBodyHigh = 0.0;

   if(!BaseCandlesAreValid(rates, atr, baseStart, baseCount, baseLow, baseHigh, baseBodyLow, baseBodyHigh))
      return false;

   int departureIndex = baseStart - 1;
   int baseEnd = baseStart + baseCount - 1;
   double departureRange = MathMax(g_point, rates[departureIndex].high - rates[departureIndex].low);
   double departureBody = MathAbs(rates[departureIndex].close - rates[departureIndex].open);
   double departureAtr = MathMax(g_point, atr[departureIndex]);
   double impulse = baseHigh - rates[departureIndex].close;
   double departureRatio = impulse / departureAtr;

   if(rates[departureIndex].close >= rates[departureIndex].open)
      return false;

   if(rates[departureIndex].close >= baseLow)
      return false;

   if(departureBody / departureRange < 0.60)
      return false;

   if(departureRatio < DepartureATRMultiplier)
      return false;

   double structureLow = LowestLow(rates, baseEnd + 1, StructureBreakLookback);
   if(rates[departureIndex].close >= structureLow)
      return false;

   double zoneLow = NormalizePrice(baseBodyLow);
   double zoneHigh = NormalizePrice(baseHigh);

   if(!ZoneWidthAllowed(zoneLow, zoneHigh, atr[baseStart]))
      return false;

   int touches = 0;
   bool invalidated = false;
   CountTouchesAndInvalidation(false, zoneLow, zoneHigh, departureIndex - 1, rates, touches, invalidated);

   if(invalidated)
      return false;

   FillZone(zone,
            false,
            zoneLow,
            zoneHigh,
            rates[baseStart].time,
            touches,
            departureRatio,
            ClassifySupplyPattern(rates, baseEnd + 1, baseLow, baseHigh));

   return true;
}

bool BaseCandlesAreValid(MqlRates &rates[],
                         double &atr[],
                         const int baseStart,
                         const int baseCount,
                         double &baseLow,
                         double &baseHigh,
                         double &baseBodyLow,
                         double &baseBodyHigh)
{
   baseLow = DBL_MAX;
   baseHigh = -DBL_MAX;
   baseBodyLow = DBL_MAX;
   baseBodyHigh = -DBL_MAX;

   for(int i = baseStart; i < baseStart + baseCount; i++)
   {
      double candleRange = rates[i].high - rates[i].low;
      double candleBody = MathAbs(rates[i].close - rates[i].open);

      if(candleRange <= g_point || atr[i] <= g_point)
         return false;

      if((candleBody / candleRange) * 100.0 > BaseMaxBodyPercent)
         return false;

      if(candleRange > atr[i] * BaseMaxRangeATR)
         return false;

      baseLow = MathMin(baseLow, rates[i].low);
      baseHigh = MathMax(baseHigh, rates[i].high);
      baseBodyLow = MathMin(baseBodyLow, MathMin(rates[i].open, rates[i].close));
      baseBodyHigh = MathMax(baseBodyHigh, MathMax(rates[i].open, rates[i].close));
   }

   return true;
}

void CountTouchesAndInvalidation(const bool isDemand,
                                 const double zoneLow,
                                 const double zoneHigh,
                                 const int newestIndex,
                                 MqlRates &rates[],
                                 int &touches,
                                 bool &invalidated)
{
   touches = 0;
   invalidated = false;
   bool wasOutside = true;

   for(int i = newestIndex; i >= 1; i--)
   {
      if(isDemand && rates[i].close < zoneLow)
      {
         invalidated = true;
         return;
      }

      if(!isDemand && rates[i].close > zoneHigh)
      {
         invalidated = true;
         return;
      }

      bool touched = (rates[i].low <= zoneHigh && rates[i].high >= zoneLow);

      if(touched && wasOutside)
         touches++;

      wasOutside = !touched;
   }
}

double HighestHigh(MqlRates &rates[], const int startIndex, const int count)
{
   double result = -DBL_MAX;

   for(int i = startIndex; i < startIndex + count; i++)
      result = MathMax(result, rates[i].high);

   return result;
}

double LowestLow(MqlRates &rates[], const int startIndex, const int count)
{
   double result = DBL_MAX;

   for(int i = startIndex; i < startIndex + count; i++)
      result = MathMin(result, rates[i].low);

   return result;
}

bool ZoneWidthAllowed(const double zoneLow, const double zoneHigh, const double atrValue)
{
   double width = MathAbs(zoneHigh - zoneLow);

   if(width <= g_point)
      return false;

   if(atrValue <= g_point)
      return false;

   if(width > atrValue * MaxZoneWidthATR)
      return false;

   return true;
}

string ClassifyDemandPattern(MqlRates &rates[], const int preBaseIndex, const double baseLow, const double baseHigh)
{
   if(rates[preBaseIndex].close < baseLow)
      return "Drop-Base-Rally";

   return "Rally-Base-Rally";
}

string ClassifySupplyPattern(MqlRates &rates[], const int preBaseIndex, const double baseLow, const double baseHigh)
{
   if(rates[preBaseIndex].close > baseHigh)
      return "Rally-Base-Drop";

   return "Drop-Base-Drop";
}

void FillZone(SupplyDemandZone &zone,
              const bool isDemand,
              const double zoneLow,
              const double zoneHigh,
              const datetime sourceTime,
              const int touches,
              const double departureRatio,
              const string pattern)
{
   zone.isDemand = isDemand;
   zone.low = NormalizePrice(MathMin(zoneLow, zoneHigh));
   zone.high = NormalizePrice(MathMax(zoneLow, zoneHigh));
   zone.proximal = (isDemand ? zone.high : zone.low);
   zone.distal = (isDemand ? zone.low : zone.high);
   zone.sourceTime = sourceTime;
   zone.touches = touches;
   zone.departureAtrRatio = departureRatio;
   zone.pattern = pattern;
   zone.active = true;
   zone.score = 0;
   zone.name = ZONE_OBJECT_PREFIX +
               (isDemand ? "DEMAND_" : "SUPPLY_") +
               IntegerToString((long)sourceTime);
}

bool AddZoneIfUnique(SupplyDemandZone &zone)
{
   for(int i = 0; i < ArraySize(g_zones); i++)
   {
      if(g_zones[i].isDemand == zone.isDemand &&
         MathAbs((double)(g_zones[i].sourceTime - zone.sourceTime)) < PeriodSeconds(ZoneTimeframe))
         return false;
   }

   int next = ArraySize(g_zones);
   ArrayResize(g_zones, next + 1);
   g_zones[next] = zone;
   return true;
}

//+------------------------------------------------------------------+
//| Entry evaluation                                                  |
//+------------------------------------------------------------------+
bool IsNewSignalBar()
{
   ENUM_TIMEFRAMES signalTf = SignalTimeframe();
   datetime barTime = iTime(g_symbol, signalTf, 0);

   if(barTime <= 0)
      return false;

   if(barTime == g_lastSignalBarTime)
      return false;

   g_lastSignalBarTime = barTime;
   return true;
}

ENUM_TIMEFRAMES SignalTimeframe()
{
   if(UseConfirmationTimeframe)
      return ConfirmationTimeframe;

   return EntryTimeframe;
}

void EvaluateEntry()
{
   SetStatus("Checking closed candle for a Gold supply/demand setup", "");

   if(!AllGuardrailsAllowTrading())
      return;

   int signal = 0;
   int zoneIndex = -1;
   double stopLoss = 0.0;
   double takeProfit = 0.0;
   double entryPrice = 0.0;
   int score = 0;
   string setupDetails = "";

   if(!FindTradeCandidate(signal, zoneIndex, entryPrice, stopLoss, takeProfit, score, setupDetails))
   {
      SetStatus("Waiting for a clean zone retest", setupDetails);
      return;
   }

   if(score < MinimumZoneScore)
   {
      string reason = "Setup skipped: zone score " + IntegerToString(score) +
                      " is below minimum " + IntegerToString(MinimumZoneScore) + ".";
      SetStatus("Setup found but score is too low", reason);
      LogTrade("SKIP", reason);
      return;
   }

   OpenTrade(signal, g_zones[zoneIndex], entryPrice, stopLoss, takeProfit, score, setupDetails);
}

bool FindTradeCandidate(int &signal,
                        int &zoneIndex,
                        double &entryPrice,
                        double &stopLoss,
                        double &takeProfit,
                        int &score,
                        string &setupDetails)
{
   signal = 0;
   zoneIndex = -1;
   entryPrice = 0.0;
   stopLoss = 0.0;
   takeProfit = 0.0;
   score = 0;
   setupDetails = "No active zone has a completed retest confirmation.";

   if(ArraySize(g_zones) <= 0)
   {
      setupDetails = "No active supply or demand zones are available yet.";
      return false;
   }

   MqlTick tick;
   if(!SymbolInfoTick(g_symbol, tick))
   {
      setupDetails = "Tick data unavailable.";
      return false;
   }

   MqlRates confirmRates[];
   ArraySetAsSeries(confirmRates, true);

   if(CopyRates(g_symbol, SignalTimeframe(), 0, 4, confirmRates) < 4)
   {
      setupDetails = "Confirmation candle data unavailable.";
      return false;
   }

   double entryAtr = EntryATR(1);
   if(entryAtr <= g_point)
   {
      setupDetails = "Entry ATR unavailable.";
      return false;
   }

   int bias = GetTrendBias();

   for(int i = 0; i < ArraySize(g_zones); i++)
   {
      SupplyDemandZone zone = g_zones[i];

      if(!zone.active)
         continue;

      if(MaxZoneTouches > 0 && zone.touches >= MaxZoneTouches)
         continue;

      if(PreferFreshZones && zone.touches > 0)
         continue;

      if(AvoidDuplicateEntriesFromSameZone && ZoneWasTraded(zone))
         continue;

      int candidateSignal = (zone.isDemand ? 1 : -1);

      if(candidateSignal == 1 && !AllowBuy)
         continue;

      if(candidateSignal == -1 && !AllowSell)
         continue;

      if(UseTrendFilter && bias != candidateSignal)
         continue;

      string firstCandleDetails = "";
      if(!FirstCandleAllowsSignal(candidateSignal, firstCandleDetails))
      {
         setupDetails = firstCandleDetails;
         continue;
      }

      double candidateEntry = (candidateSignal == 1 ? tick.ask : tick.bid);

      if(!PriceIsNearZone(candidateSignal, zone, candidateEntry, entryAtr))
         continue;

      if(UseConfirmationEntry)
      {
         if(candidateSignal == 1 && !DemandConfirmation(confirmRates[1], zone))
            continue;

         if(candidateSignal == -1 && !SupplyConfirmation(confirmRates[1], zone))
            continue;
      }
      else if(AllowBlindLimitEntry)
      {
         if(!PriceInsideZone(candidateEntry, zone))
            continue;
      }
      else
      {
         setupDetails = "Confirmation entry is disabled, but blind entries are also disabled.";
         return false;
      }

      double candidateSL = 0.0;
      double candidateTP = 0.0;
      string riskDetails = "";

      if(!BuildStopsAndTargets(candidateSignal, zone, candidateEntry, entryAtr, candidateSL, candidateTP, riskDetails))
      {
         setupDetails = riskDetails;
         continue;
      }

      int candidateScore = CalculateZoneScore(zone, candidateSignal, candidateEntry, candidateSL, candidateTP);

      signal = candidateSignal;
      zoneIndex = i;
      entryPrice = NormalizePrice(candidateEntry);
      stopLoss = candidateSL;
      takeProfit = candidateTP;
      score = candidateScore;
      setupDetails = (candidateSignal == 1 ? "BUY demand retest confirmed. " : "SELL supply retest confirmed. ") +
                     zone.pattern +
                     ", zone=" + PriceToString(zone.low) + "-" + PriceToString(zone.high) +
                     ", score=" + IntegerToString(candidateScore) + ".";
      g_lastSetup = setupDetails;
      return true;
   }

   return false;
}

bool PriceIsNearZone(const int signal, SupplyDemandZone &zone, const double price, const double atrValue)
{
   double maxDistance = MathMax(g_point, atrValue * MaxEntryDistanceFromZoneATR);

   if(signal == 1)
   {
      if(price < zone.low)
         return false;

      return (price <= zone.high + maxDistance);
   }

   if(price > zone.high)
      return false;

   return (price >= zone.low - maxDistance);
}

bool PriceInsideZone(const double price, SupplyDemandZone &zone)
{
   return (price >= zone.low && price <= zone.high);
}

bool DemandConfirmation(MqlRates &bar, SupplyDemandZone &zone)
{
   if(!CandleTouchesZone(bar, zone))
      return false;

   double range = MathMax(g_point, bar.high - bar.low);
   double body = MathAbs(bar.close - bar.open);
   double lowerWick = MathMin(bar.open, bar.close) - bar.low;
   bool bullish = (bar.close > bar.open);
   bool strongClose = (bar.close >= bar.low + range * StrongClosePercent / 100.0);
   bool pinBar = (lowerWick >= body * PinBarWickToBodyRatio);
   bool engulfing = IsBullishEngulfing();

   return bullish && (strongClose || pinBar || engulfing) && bar.close > (zone.low + zone.high) * 0.50;
}

bool SupplyConfirmation(MqlRates &bar, SupplyDemandZone &zone)
{
   if(!CandleTouchesZone(bar, zone))
      return false;

   double range = MathMax(g_point, bar.high - bar.low);
   double body = MathAbs(bar.close - bar.open);
   double upperWick = bar.high - MathMax(bar.open, bar.close);
   bool bearish = (bar.close < bar.open);
   bool strongClose = (bar.close <= bar.high - range * StrongClosePercent / 100.0);
   bool pinBar = (upperWick >= body * PinBarWickToBodyRatio);
   bool engulfing = IsBearishEngulfing();

   return bearish && (strongClose || pinBar || engulfing) && bar.close < (zone.low + zone.high) * 0.50;
}

bool IsBullishEngulfing()
{
   MqlRates rates[];
   ArraySetAsSeries(rates, true);

   if(CopyRates(g_symbol, SignalTimeframe(), 0, 3, rates) < 3)
      return false;

   bool previousBearish = (rates[2].close < rates[2].open);
   bool currentBullish = (rates[1].close > rates[1].open);

   return previousBearish &&
          currentBullish &&
          rates[1].open <= rates[2].close &&
          rates[1].close >= rates[2].open;
}

bool IsBearishEngulfing()
{
   MqlRates rates[];
   ArraySetAsSeries(rates, true);

   if(CopyRates(g_symbol, SignalTimeframe(), 0, 3, rates) < 3)
      return false;

   bool previousBullish = (rates[2].close > rates[2].open);
   bool currentBearish = (rates[1].close < rates[1].open);

   return previousBullish &&
          currentBearish &&
          rates[1].open >= rates[2].close &&
          rates[1].close <= rates[2].open;
}

bool CandleTouchesZone(MqlRates &bar, SupplyDemandZone &zone)
{
   return (bar.low <= zone.high && bar.high >= zone.low);
}

bool BuildStopsAndTargets(const int signal,
                          SupplyDemandZone &zone,
                          const double entryPrice,
                          const double atrValue,
                          double &stopLoss,
                          double &takeProfit,
                          string &details)
{
   double buffer = atrValue * StopATRBuffer;

   if(signal == 1)
      stopLoss = NormalizePrice(zone.distal - buffer);
   else
      stopLoss = NormalizePrice(zone.distal + buffer);

   double riskDistance = MathAbs(entryPrice - stopLoss);
   double stopPoints = riskDistance / g_point;

   if(stopPoints <= g_stopLevelPoints + 2)
   {
      details = "SL rejected: stop distance " + DoubleToString(stopPoints, 1) +
                " points is too close to broker stop level.";
      return false;
   }

   if(MaxStopDistanceATR > 0.0 && riskDistance > atrValue * MaxStopDistanceATR)
   {
      details = "SL rejected: stop distance is larger than " +
                DoubleToString(MaxStopDistanceATR, 2) + " x ATR.";
      return false;
   }

   takeProfit = ComputeTargetPrice(signal, entryPrice, riskDistance);
   double rr = MathAbs(takeProfit - entryPrice) / riskDistance;

   if(rr < MinimumRewardRisk)
   {
      details = "Target rejected: available RR " + DoubleToString(rr, 2) +
                " is below minimum " + DoubleToString(MinimumRewardRisk, 2) + ".";
      return false;
   }

   takeProfit = NormalizePrice(takeProfit);
   details = "Stops and target accepted. RR=" + DoubleToString(rr, 2) + ".";
   return true;
}

double ComputeTargetPrice(const int signal, const double entryPrice, const double riskDistance)
{
   double targetR = TP2_R;
   double target = (signal == 1 ? entryPrice + riskDistance * targetR
                                : entryPrice - riskDistance * targetR);

   if(!UseOpposingZoneAsTarget)
      return target;

   double opposingTarget = NearestOpposingZoneTarget(signal, entryPrice);

   if(opposingTarget <= 0.0)
      return target;

   double opposingRR = MathAbs(opposingTarget - entryPrice) / riskDistance;

   if(opposingRR >= AggressiveRewardRisk)
      return (signal == 1 ? entryPrice + riskDistance * AggressiveRewardRisk
                          : entryPrice - riskDistance * AggressiveRewardRisk);

   if(opposingRR >= MinimumRewardRisk)
      return opposingTarget;

   return opposingTarget;
}

double NearestOpposingZoneTarget(const int signal, const double entryPrice)
{
   double target = 0.0;

   for(int i = 0; i < ArraySize(g_zones); i++)
   {
      SupplyDemandZone zone = g_zones[i];

      if(signal == 1 && !zone.isDemand && zone.low > entryPrice)
      {
         if(target <= 0.0 || zone.low < target)
            target = zone.low;
      }

      if(signal == -1 && zone.isDemand && zone.high < entryPrice)
      {
         if(target <= 0.0 || zone.high > target)
            target = zone.high;
      }
   }

   return target;
}

int CalculateZoneScore(SupplyDemandZone &zone,
                       const int signal,
                       const double entryPrice,
                       const double stopLoss,
                       const double takeProfit)
{
   int score = 0;

   if(zone.touches == 0)
      score += 20;
   else if(zone.touches == 1)
      score += 10;

   double departureScore = MathMin(20.0, 10.0 + (zone.departureAtrRatio / DepartureATRMultiplier) * 10.0);
   score += (int)MathRound(departureScore);

   double zoneWidth = MathAbs(zone.high - zone.low);
   double atrValue = EntryATR(1);

   if(atrValue > g_point)
   {
      double widthRatio = zoneWidth / atrValue;
      if(widthRatio <= 0.60)
         score += 15;
      else if(widthRatio <= MaxZoneWidthATR)
         score += 8;
   }

   int bias = GetTrendBias();
   if(!UseTrendFilter)
      score += 15;
   else if(bias == signal)
      score += 15;

   double rr = MathAbs(takeProfit - entryPrice) / MathAbs(entryPrice - stopLoss);
   if(rr >= AggressiveRewardRisk)
      score += 15;
   else if(rr >= MinimumRewardRisk)
      score += 12;
   else if(rr >= 1.50)
      score += 6;

   if(CurrentSpreadPoints() <= MaxSpreadPoints)
      score += 5;

   if(IsTradingSession())
      score += 5;

   if(VolatilityAllowed(false))
      score += 5;

   if(score > 100)
      score = 100;

   return score;
}

//+------------------------------------------------------------------+
//| Order placement                                                   |
//+------------------------------------------------------------------+
bool OpenTrade(const int signal,
               SupplyDemandZone &zone,
               const double entryPrice,
               const double stopLoss,
               const double takeProfit,
               const int score,
               const string setupDetails)
{
   double stopPoints = MathAbs(entryPrice - stopLoss) / g_point;
   string lotDetails = "";
   double volume = CalculateRiskVolume(stopPoints, lotDetails);

   if(volume <= 0.0)
   {
      SetStatus("Trade blocked by lot sizing", lotDetails);
      LogTrade("SKIP", lotDetails);
      return false;
   }

   ENUM_ORDER_TYPE orderType = (signal == 1 ? ORDER_TYPE_BUY : ORDER_TYPE_SELL);

   if(!MarginAllowed(orderType, volume, entryPrice))
      return false;

   string comment = (signal == 1 ? "Gold S/D Demand Buy" : "Gold S/D Supply Sell");

   string message = (signal == 1 ? "Opening BUY. " : "Opening SELL. ") +
                    setupDetails +
                    " Volume=" + DoubleToString(volume, VolumeDigits()) +
                    ", SL=" + PriceToString(stopLoss) +
                    ", TP=" + PriceToString(takeProfit) +
                    ", score=" + IntegerToString(score) + ".";

   SetStatus("Sending Gold supply/demand trade", message);
   Print(message);
   LogTrade("OPEN_ATTEMPT", message + " " + lotDetails);

   bool sent = trade.PositionOpen(g_symbol, orderType, volume, NormalizePrice(entryPrice), stopLoss, takeProfit, comment);

   if(!sent)
   {
      string fail = "Order failed. Retcode=" + IntegerToString((int)trade.ResultRetcode()) +
                    ", description=" + trade.ResultRetcodeDescription() +
                    ", error=" + IntegerToString(GetLastError()) + ".";
      SetStatus("Order send failed", fail);
      LogTrade("OPEN_FAILED", fail);
      return false;
   }

   RememberTradedZone(zone);
   StoreOpenedPositionState(stopPoints);

   string sideText = (signal == 1 ? "BUY" : "SELL");
   g_lastTradeAction = "Opened " + sideText +
                       " at " + PriceToString(entryPrice) +
                       ", SL " + PriceToString(stopLoss) +
                       ", TP " + PriceToString(takeProfit) + ".";
   SetStatus("Trade open and being managed", g_lastTradeAction);
   LogTrade("OPENED", g_lastTradeAction);

   return true;
}

double CalculateRiskVolume(const double stopLossPoints, string &details)
{
   double riskPercent = EffectiveRiskPercent();
   double riskMoney = AccountInfoDouble(ACCOUNT_EQUITY) * riskPercent / 100.0;
   double valuePerPointPerLot = g_tickValue * g_point / g_tickSize;

   if(stopLossPoints <= 0.0 || valuePerPointPerLot <= 0.0)
   {
      details = "Lot rejected: invalid stop distance or tick value.";
      return 0.0;
   }

   double rawLots = riskMoney / (stopLossPoints * valuePerPointPerLot);
   double normalizedLots = MathFloor(rawLots / g_lotStep) * g_lotStep;

   if(normalizedLots < g_minLot)
   {
      double minLotRisk = g_minLot * stopLossPoints * valuePerPointPerLot;

      if(minLotRisk > riskMoney + 0.01)
      {
         details = "Lot rejected: broker minimum lot " + DoubleToString(g_minLot, VolumeDigits()) +
                   " risks about " + DoubleToString(minLotRisk, 2) +
                   ", above allowed risk " + DoubleToString(riskMoney, 2) + ".";
         return 0.0;
      }

      normalizedLots = g_minLot;
   }

   normalizedLots = MathMin(normalizedLots, g_maxLot);
   normalizedLots = NormalizeDouble(normalizedLots, VolumeDigits());

   double actualRisk = normalizedLots * stopLossPoints * valuePerPointPerLot;

   if(actualRisk > riskMoney * 1.02)
   {
      details = "Lot rejected: actual estimated risk " + DoubleToString(actualRisk, 2) +
                " exceeds allowed risk " + DoubleToString(riskMoney, 2) + ".";
      return 0.0;
   }

   details = "Lot calculation: risk=" + DoubleToString(riskPercent, 2) +
             "%, allowed=" + DoubleToString(riskMoney, 2) +
             ", stopPoints=" + DoubleToString(stopLossPoints, 1) +
             ", rawLots=" + DoubleToString(rawLots, 4) +
             ", finalLots=" + DoubleToString(normalizedLots, VolumeDigits()) +
             ", estimatedRisk=" + DoubleToString(actualRisk, 2) + ".";

   LogTrade("LOT", details);
   return normalizedLots;
}

bool MarginAllowed(const ENUM_ORDER_TYPE orderType, const double volume, const double price)
{
   double requiredMargin = 0.0;

   if(!OrderCalcMargin(orderType, g_symbol, volume, price, requiredMargin))
   {
      string reason = "Trade skipped: margin calculation failed. Error=" + IntegerToString(GetLastError()) + ".";
      SetStatus("Trade blocked by margin check", reason);
      LogTrade("SKIP", reason);
      return false;
   }

   double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);

   if(requiredMargin > freeMargin)
   {
      string reason = "Trade skipped: not enough free margin. Required=" +
                      DoubleToString(requiredMargin, 2) +
                      ", free=" + DoubleToString(freeMargin, 2) + ".";
      SetStatus("Trade blocked by free margin", reason);
      LogTrade("SKIP", reason);
      return false;
   }

   return true;
}

//+------------------------------------------------------------------+
//| Position management                                               |
//+------------------------------------------------------------------+
void ManageOpenPositions()
{
   MqlTick tick;
   if(!SymbolInfoTick(g_symbol, tick))
      return;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;

      if(!IsOwnSelectedPosition())
         continue;

      ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
      double currentSL = PositionGetDouble(POSITION_SL);
      double currentTP = PositionGetDouble(POSITION_TP);
      double volume = PositionGetDouble(POSITION_VOLUME);
      double currentPrice = (type == POSITION_TYPE_BUY ? tick.bid : tick.ask);
      double profitPoints = (type == POSITION_TYPE_BUY ? (currentPrice - openPrice) / g_point
                                                       : (openPrice - currentPrice) / g_point);
      double riskPoints = StoredRiskPoints(ticket, openPrice, currentSL);

      if(riskPoints <= 0.0)
         continue;

      bool tp1Done = GlobalVariableCheck(PositionStateKey("TP1", ticket));

      if(!tp1Done && profitPoints >= riskPoints * TP1_R)
      {
         HandleTP1(ticket, type, openPrice, currentTP, volume);
         GlobalVariableSet(PositionStateKey("TP1", ticket), 1.0);
      }

      if(UseATRTrailingAfterTP2 && profitPoints >= riskPoints * TP2_R)
         TrailAfterTP2(ticket, type, currentSL, currentTP);
   }
}

void HandleTP1(const ulong ticket,
               const ENUM_POSITION_TYPE type,
               const double openPrice,
               const double currentTP,
               const double currentVolume)
{
   bool partialClosed = false;

   if(UsePartialClose && TP1_ClosePercent > 0.0 && TP1_ClosePercent < 100.0)
   {
      double closeVolume = NormalizeCloseVolume(currentVolume * TP1_ClosePercent / 100.0, currentVolume);

      if(closeVolume >= g_minLot)
      {
         if(trade.PositionClosePartial(ticket, closeVolume, MaxSlippagePoints))
         {
            partialClosed = true;
            g_lastManagementAction = "TP1 hit: partial close completed for " +
                                     DoubleToString(closeVolume, VolumeDigits()) + " lots.";
            LogTrade("PARTIAL_CLOSE", g_lastManagementAction);
         }
         else
         {
            string fail = "TP1 partial close failed. Retcode=" +
                          IntegerToString((int)trade.ResultRetcode()) +
                          ", description=" + trade.ResultRetcodeDescription() + ".";
            LogTrade("PARTIAL_FAILED", fail);
         }
      }
      else
      {
         LogTrade("PARTIAL_SKIPPED", "TP1 reached, but broker minimum lot prevents a safe partial close.");
      }
   }

   if(MoveSLToBreakevenAfterTP1)
   {
      double breakEvenSL = openPrice;

      if(type == POSITION_TYPE_BUY)
         breakEvenSL = NormalizePrice(openPrice + g_point);
      else
         breakEvenSL = NormalizePrice(openPrice - g_point);

      if(trade.PositionModify(ticket, breakEvenSL, currentTP))
      {
         g_lastManagementAction = (partialClosed ? g_lastManagementAction + " " : "") +
                                  "SL moved to breakeven after TP1.";
         LogTrade("BREAKEVEN", g_lastManagementAction);
      }
      else
      {
         LogTrade("BREAKEVEN_FAILED", "Breakeven move failed. Retcode=" +
                                     IntegerToString((int)trade.ResultRetcode()) +
                                     ", description=" + trade.ResultRetcodeDescription() + ".");
      }
   }

   SetStatus("Managing open trade after TP1", g_lastManagementAction);
}

void TrailAfterTP2(const ulong ticket,
                   const ENUM_POSITION_TYPE type,
                   const double currentSL,
                   const double currentTP)
{
   double atrValue = EntryATR(1);
   if(atrValue <= g_point)
      return;

   MqlTick tick;
   if(!SymbolInfoTick(g_symbol, tick))
      return;

   double candidateSL = currentSL;

   if(type == POSITION_TYPE_BUY)
   {
      candidateSL = NormalizePrice(tick.bid - atrValue * ATRTrailingMultiplier);

      if(candidateSL <= currentSL + g_point || candidateSL >= tick.bid)
         return;
   }
   else
   {
      candidateSL = NormalizePrice(tick.ask + atrValue * ATRTrailingMultiplier);

      if(currentSL > 0.0 && candidateSL >= currentSL - g_point)
         return;

      if(candidateSL <= tick.ask)
         return;
   }

   if(trade.PositionModify(ticket, candidateSL, currentTP))
   {
      g_lastManagementAction = "ATR trailing stop updated to " + PriceToString(candidateSL) + ".";
      SetStatus("Trailing open trade after TP2", g_lastManagementAction);
      LogTrade("TRAIL", g_lastManagementAction);
   }
}

double NormalizeCloseVolume(const double requestedVolume, const double currentVolume)
{
   double closeVolume = MathFloor(requestedVolume / g_lotStep) * g_lotStep;
   closeVolume = NormalizeDouble(closeVolume, VolumeDigits());

   if(closeVolume < g_minLot)
      return 0.0;

   double remainingVolume = NormalizeDouble(currentVolume - closeVolume, VolumeDigits());

   if(remainingVolume > 0.0 && remainingVolume < g_minLot)
      return 0.0;

   if(closeVolume >= currentVolume)
      return 0.0;

   return closeVolume;
}

void StoreOpenedPositionState(const double riskPoints)
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;

      if(IsOwnSelectedPosition())
      {
         GlobalVariableSet(PositionStateKey("RISK", ticket), riskPoints);
         return;
      }
   }
}

double StoredRiskPoints(const ulong ticket, const double openPrice, const double currentSL)
{
   string key = PositionStateKey("RISK", ticket);

   if(GlobalVariableCheck(key))
      return GlobalVariableGet(key);

   if(currentSL > 0.0)
   {
      double recovered = MathAbs(openPrice - currentSL) / g_point;
      GlobalVariableSet(key, recovered);
      return recovered;
   }

   return 0.0;
}

string PositionStateKey(const string name, const ulong ticket)
{
   return EA_NAME + "_" + name + "_" + IntegerToString((long)MagicNumber) + "_" + IntegerToString((long)ticket);
}

//+------------------------------------------------------------------+
//| Guardrails                                                        |
//+------------------------------------------------------------------+
bool AllGuardrailsAllowTrading()
{
   if(!TradingPermissionsAllowed())
      return false;

   if(UseNewsFilter)
   {
      string reason = "News filter placeholder is enabled. Reliable calendar integration is not implemented, so trading is blocked safely.";
      SetStatus("Blocked by news-filter placeholder", reason);
      LogGuardrail("NEWS_PLACEHOLDER", reason);
      return false;
   }

   if(DrawdownLockActive())
      return false;

   if(BlockWhenAnyGoldPositionExists && AnyGoldPositionCount() > OwnOpenPositionCount())
   {
      string reason = "A Gold position exists that was not opened by this EA. New entries are blocked to avoid hedging or interfering with manual trades.";
      SetStatus("Waiting: manual Gold position detected", reason);
      LogGuardrail("MANUAL_POSITION", reason);
      return false;
   }

   if(OwnOpenPositionCount() >= MaxOpenTrades)
   {
      string reason = "Max open trades reached. The EA is managing existing exposure.";
      SetStatus("Waiting: max open trades reached", reason);
      return false;
   }

   if(!SpreadAllowed(true))
      return false;

   if(!VolatilityAllowed(true))
      return false;

   if(!IsTradingSession())
   {
      string reason = "Outside configured Gold trading session or inside rollover window.";
      SetStatus("Waiting for London/New York session", reason);
      return false;
   }

   string firstCandleDetails = "";
   if(!FirstCandleAllowsSignal(0, firstCandleDetails))
   {
      SetStatus("Waiting: First Candle filter", firstCandleDetails);
      LogGuardrail("FIRST_CANDLE", firstCandleDetails);
      return false;
   }

   if(!DailyWeeklyLimitsAllowTrading())
      return false;

   if(!CooldownAllowsTrading())
      return false;

   return true;
}

bool TradingPermissionsAllowed()
{
   if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED))
   {
      SetStatus("AutoTrading is OFF", "Terminal AutoTrading is disabled.");
      return false;
   }

   if(!MQLInfoInteger(MQL_TRADE_ALLOWED))
   {
      SetStatus("EA trading permission is OFF", "Expert Advisor trading permission is disabled.");
      return false;
   }

   if(!AccountInfoInteger(ACCOUNT_TRADE_ALLOWED))
   {
      SetStatus("Account trading is not allowed", "Broker/account reports trading is disabled.");
      return false;
   }

   return true;
}

bool DailyWeeklyLimitsAllowTrading()
{
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double todayPnl = ClosedProfitSince(DayStart(TimeCurrent()));
   double weekPnl = ClosedProfitSince(WeekStart(TimeCurrent()));
   double dailyLossLimit = balance * DailyLossLimitPercent / 100.0;
   double weeklyLossLimit = balance * WeeklyLossLimitPercent / 100.0;
   double dailyTarget = balance * DailyProfitTargetPercent / 100.0;
   double weeklyTarget = balance * WeeklyProfitTargetPercent / 100.0;

   if(DailyLossLimitPercent > 0.0 && todayPnl <= -dailyLossLimit)
   {
      string reason = "Daily loss limit reached. Today P/L=" + DoubleToString(todayPnl, 2) + ".";
      SetStatus("Stopped for the day: daily loss limit", reason);
      LogGuardrail("DAILY_LOSS", reason);
      return false;
   }

   if(WeeklyLossLimitPercent > 0.0 && weekPnl <= -weeklyLossLimit)
   {
      string reason = "Weekly loss limit reached. Week P/L=" + DoubleToString(weekPnl, 2) + ".";
      SetStatus("Stopped for the week: weekly loss limit", reason);
      LogGuardrail("WEEKLY_LOSS", reason);
      return false;
   }

   if(EnableIncomeProtection && StopAfterDailyTarget &&
      DailyProfitTargetPercent > 0.0 && todayPnl >= dailyTarget)
   {
      string reason = "Daily profit target reached. Today P/L=" + DoubleToString(todayPnl, 2) + ".";
      SetStatus("Income protected: daily target reached", reason);
      LogGuardrail("DAILY_TARGET", reason);
      return false;
   }

   if(EnableIncomeProtection && StopAfterWeeklyTarget &&
      WeeklyProfitTargetPercent > 0.0 && weekPnl >= weeklyTarget)
   {
      string reason = "Weekly profit target reached. Week P/L=" + DoubleToString(weekPnl, 2) + ".";
      SetStatus("Income protected: weekly target reached", reason);
      LogGuardrail("WEEKLY_TARGET", reason);
      return false;
   }

   if(MaxTradesPerDay > 0 && TradeCountSince(DayStart(TimeCurrent())) >= MaxTradesPerDay)
   {
      string reason = "Max trades per day reached.";
      SetStatus("Stopped for the day: trade count limit", reason);
      LogGuardrail("MAX_TRADES_DAY", reason);
      return false;
   }

   int consecutiveLosses = ConsecutiveLossesToday();

   if(MaxConsecutiveLossesPerDay > 0 && consecutiveLosses >= MaxConsecutiveLossesPerDay)
   {
      string reason = "Consecutive daily losses reached: " + IntegerToString(consecutiveLosses) + ".";
      SetStatus("Stopped for the day: consecutive losses", reason);
      LogGuardrail("CONSECUTIVE_LOSSES", reason);
      return false;
   }

   return true;
}

bool CooldownAllowsTrading()
{
   datetime lastClosed = LastClosedTradeTime(false);
   datetime lastLoss = LastClosedTradeTime(true);
   datetime now = TimeCurrent();

   if(lastLoss > 0 && CooldownAfterLossMinutes > 0 && now - lastLoss < CooldownAfterLossMinutes * 60)
   {
      int remaining = (int)MathCeil((CooldownAfterLossMinutes * 60 - (now - lastLoss)) / 60.0);
      string reason = "Cooldown after loss active. Minutes remaining: " + IntegerToString(remaining) + ".";
      SetStatus("Cooling down after a loss", reason);
      return false;
   }

   if(lastClosed > 0 && CooldownAfterTradeCloseMinutes > 0 && now - lastClosed < CooldownAfterTradeCloseMinutes * 60)
   {
      int remaining = (int)MathCeil((CooldownAfterTradeCloseMinutes * 60 - (now - lastClosed)) / 60.0);
      string reason = "Cooldown after closed trade active. Minutes remaining: " + IntegerToString(remaining) + ".";
      SetStatus("Cooling down after a closed trade", reason);
      return false;
   }

   return true;
}

bool DrawdownLockActive()
{
   string lockKey = DrawdownLockKey();

   if(ManualResetDrawdownLock && GlobalVariableCheck(lockKey))
   {
      GlobalVariableDel(lockKey);
      LogGuardrail("DRAWDOWN_RESET", "Manual reset input cleared the drawdown lock.");
   }

   if(GlobalVariableCheck(lockKey))
   {
      string reason = "Max equity drawdown lock is active. Set ManualResetDrawdownLock=true and reload EA to reset.";
      SetStatus("Trading disabled by max drawdown lock", reason);
      return true;
   }

   double drawdownPercent = CurrentDrawdownPercent();

   if(MaxEquityDrawdownPercent > 0.0 && drawdownPercent >= MaxEquityDrawdownPercent)
   {
      GlobalVariableSet(lockKey, drawdownPercent);
      string reason = "Max equity drawdown reached: " + DoubleToString(drawdownPercent, 2) + "%.";
      SetStatus("Trading disabled by max drawdown", reason);
      LogGuardrail("MAX_DRAWDOWN", reason);
      return true;
   }

   return false;
}

bool SpreadAllowed(const bool verbose)
{
   double spread = CurrentSpreadPoints();

   if(MaxSpreadPoints > 0 && spread > MaxSpreadPoints)
   {
      if(verbose)
      {
         string reason = "Spread too high: " + DoubleToString(spread, 1) +
                         " points, max " + IntegerToString(MaxSpreadPoints) + ".";
         SetStatus("Waiting for spread to calm down", reason);
         LogGuardrail("SPREAD", reason);
      }
      return false;
   }

   return true;
}

bool VolatilityAllowed(const bool verbose)
{
   double atrValues[];
   ArraySetAsSeries(atrValues, true);

   int copied = CopyBuffer(g_entryAtrHandle, 0, 0, 40, atrValues);
   if(copied < 20)
      return true;

   double currentAtr = atrValues[1];
   double averageAtr = 0.0;
   int averageCount = 0;

   for(int i = 2; i < copied; i++)
   {
      averageAtr += atrValues[i];
      averageCount++;
   }

   if(averageCount <= 0)
      return true;

   averageAtr /= averageCount;

   if(averageAtr <= g_point || currentAtr <= g_point)
      return true;

   if(MinATRMultiplierForVolatility > 0.0 && currentAtr < averageAtr * MinATRMultiplierForVolatility)
   {
      if(verbose)
      {
         string reason = "ATR too quiet. Current ATR is below " +
                         DoubleToString(MinATRMultiplierForVolatility, 2) + " x average.";
         SetStatus("Waiting: volatility is too quiet", reason);
         LogGuardrail("LOW_VOLATILITY", reason);
      }
      return false;
   }

   if(MaxATRMultiplierForVolatility > 0.0 && currentAtr > averageAtr * MaxATRMultiplierForVolatility)
   {
      if(verbose)
      {
         string reason = "ATR spike detected. Current ATR is above " +
                         DoubleToString(MaxATRMultiplierForVolatility, 2) + " x average.";
         SetStatus("Waiting: volatility spike", reason);
         LogGuardrail("HIGH_VOLATILITY", reason);
      }
      return false;
   }

   return true;
}

bool IsTradingSession()
{
   if(!UseSessionFilter)
      return true;

   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);

   if(AvoidRollover && HourInsideWindow(dt.hour, AvoidRolloverStartHour, AvoidRolloverEndHour))
      return false;

   if(!HourInsideWindow(dt.hour, TradeStartHour, TradeEndHour))
      return false;

   bool namedSessionEnabled = (TradeLondonSession || TradeNewYorkSession);
   if(!namedSessionEnabled)
      return true;

   bool inNamedSession = false;

   if(TradeLondonSession && HourInsideWindow(dt.hour, LondonStartHour, LondonEndHour))
      inNamedSession = true;

   if(TradeNewYorkSession && HourInsideWindow(dt.hour, NewYorkStartHour, NewYorkEndHour))
      inNamedSession = true;

   return inNamedSession;
}

bool HourInsideWindow(const int hour, const int startHour, const int endHour)
{
   if(startHour < endHour)
      return (hour >= startHour && hour < endHour);

   if(startHour > endHour)
      return (hour >= startHour || hour < endHour);

   return false;
}

//+------------------------------------------------------------------+
//| First Candle Rule filter                                          |
//+------------------------------------------------------------------+
bool FirstCandleAllowsSignal(const int signal, string &details)
{
   if(!UseFirstCandleFilter)
   {
      details = "First Candle filter disabled.";
      g_lastFirstCandleStatus = details;
      return true;
   }

   int firstBias = 0;
   bool ready = false;
   bool valid = false;

   AnalyzeFirstCandle(firstBias, ready, valid, details);
   g_lastFirstCandleStatus = details;

   if(!ready)
      return false;

   if(!valid)
      return false;

   if(signal != 0 && AllowTradeOnlyInFirstCandleDirection && firstBias != signal)
   {
      string blockedSide = (signal == 1 ? "BUY" : "SELL");
      details = "First Candle direction is " + FirstCandleBiasText(firstBias) +
                ", so " + blockedSide +
                " setups are blocked for this session.";
      g_lastFirstCandleStatus = details;
      return false;
   }

   return true;
}

void AnalyzeFirstCandle(int &bias, bool &ready, bool &valid, string &details)
{
   bias = 0;
   ready = false;
   valid = false;
   details = "First Candle filter is waiting for an active session.";

   datetime now = TimeCurrent();
   datetime sessionStart = 0;
   string sessionName = "";

   if(!ActiveFirstCandleSession(now, sessionStart, sessionName))
      return;

   int tfSeconds = PeriodSeconds(FirstCandleTimeframe);
   if(tfSeconds <= 0)
   {
      details = "First Candle timeframe is invalid.";
      return;
   }

   datetime firstCandleClose = sessionStart + (datetime)tfSeconds;

   if(now < firstCandleClose)
   {
      details = sessionName + " First Candle is still forming. Waiting until " +
                TimeToString(firstCandleClose, TIME_MINUTES) + " broker time.";
      return;
   }

   int shift = iBarShift(g_symbol, FirstCandleTimeframe, sessionStart, false);
   if(shift < 1)
   {
      details = sessionName + " First Candle has not closed or candle data is unavailable.";
      return;
   }

   MqlRates candle[];
   ArraySetAsSeries(candle, true);

   if(CopyRates(g_symbol, FirstCandleTimeframe, shift, 1, candle) != 1)
   {
      details = sessionName + " First Candle data could not be copied.";
      return;
   }

   double atrValue = FirstCandleATR(shift);
   if(atrValue <= g_point)
   {
      details = sessionName + " First Candle ATR data is unavailable.";
      return;
   }

   ready = true;

   double range = MathMax(g_point, candle[0].high - candle[0].low);
   double body = MathAbs(candle[0].close - candle[0].open);
   double bodyPercent = body / range * 100.0;
   double rangeAtr = range / atrValue;

   if(candle[0].close > candle[0].open)
      bias = 1;
   else if(candle[0].close < candle[0].open)
      bias = -1;

   if(FirstCandleMinRangeATR > 0.0 && rangeAtr < FirstCandleMinRangeATR)
   {
      details = sessionName + " First Candle is too quiet: range=" +
                DoubleToString(rangeAtr, 2) + " x ATR.";
      return;
   }

   if(SkipIfFirstCandleTooLarge && FirstCandleMaxRangeATR > 0.0 && rangeAtr > FirstCandleMaxRangeATR)
   {
      details = sessionName + " First Candle is too large to chase: range=" +
                DoubleToString(rangeAtr, 2) + " x ATR.";
      return;
   }

   if(SkipIfFirstCandleNeutral && (bias == 0 || bodyPercent < FirstCandleMinBodyPercent))
   {
      details = sessionName + " First Candle is neutral: body=" +
                DoubleToString(bodyPercent, 1) + "% of range.";
      return;
   }

   valid = true;
   details = sessionName + " First Candle is " + FirstCandleBiasText(bias) +
             ": body=" + DoubleToString(bodyPercent, 1) +
             "%, range=" + DoubleToString(rangeAtr, 2) + " x ATR.";
}

bool ActiveFirstCandleSession(const datetime now, datetime &sessionStart, string &sessionName)
{
   sessionStart = 0;
   sessionName = "";

   MqlDateTime dt;
   TimeToStruct(now, dt);
   int hour = dt.hour;

   if(UseLondonFirstCandle && TradeLondonSession && HourInsideWindow(hour, LondonStartHour, LondonEndHour))
   {
      datetime start = SessionStartTimeForWindow(now, LondonStartHour, LondonEndHour);
      if(start > sessionStart)
      {
         sessionStart = start;
         sessionName = "London";
      }
   }

   if(UseNewYorkFirstCandle && TradeNewYorkSession && HourInsideWindow(hour, NewYorkStartHour, NewYorkEndHour))
   {
      datetime start = SessionStartTimeForWindow(now, NewYorkStartHour, NewYorkEndHour);
      if(start > sessionStart)
      {
         sessionStart = start;
         sessionName = "New York";
      }
   }

   if(sessionStart > 0)
      return true;

   if(!TradeLondonSession && !TradeNewYorkSession && HourInsideWindow(hour, TradeStartHour, TradeEndHour))
   {
      sessionStart = SessionStartTimeForWindow(now, TradeStartHour, TradeEndHour);
      sessionName = "Main session";
      return true;
   }

   return false;
}

datetime SessionStartTimeForWindow(const datetime now, const int startHour, const int endHour)
{
   MqlDateTime dt;
   TimeToStruct(now, dt);
   int currentHour = dt.hour;

   dt.hour = startHour;
   dt.min = 0;
   dt.sec = 0;

   datetime start = StructToTime(dt);

   if(startHour > endHour && currentHour < endHour)
      start -= 86400;

   return start;
}

double FirstCandleATR(const int shift)
{
   double atr[];
   ArraySetAsSeries(atr, true);

   if(CopyBuffer(g_firstCandleAtrHandle, 0, shift, 1, atr) != 1)
      return 0.0;

   return atr[0];
}

string FirstCandleBiasText(const int bias)
{
   if(bias == 1)
      return "bullish";

   if(bias == -1)
      return "bearish";

   return "neutral";
}

//+------------------------------------------------------------------+
//| Trend bias                                                        |
//+------------------------------------------------------------------+
int GetTrendBias()
{
   if(!UseTrendFilter)
      return 0;

   double h1Fast = 0.0;
   double h1Slow = 0.0;
   double h4Fast = 0.0;
   double h4Slow = 0.0;

   if(!CopyOneBuffer(g_h1FastHandle, 1, h1Fast) ||
      !CopyOneBuffer(g_h1SlowHandle, 1, h1Slow) ||
      !CopyOneBuffer(g_h4FastHandle, 1, h4Fast) ||
      !CopyOneBuffer(g_h4SlowHandle, 1, h4Slow))
      return 0;

   double h1Close = iClose(g_symbol, BiasTimeframeH1, 1);
   double h4Close = iClose(g_symbol, BiasTimeframeH4, 1);

   bool h1Bullish = (h1Close > h1Fast && h1Close > h1Slow);
   bool h1Bearish = (h1Close < h1Fast && h1Close < h1Slow);
   bool h4Bullish = (h4Close > h4Fast && h4Close > h4Slow);
   bool h4Bearish = (h4Close < h4Fast && h4Close < h4Slow);

   if(h1Bullish && !h4Bearish)
      return 1;

   if(h1Bearish && !h4Bullish)
      return -1;

   return 0;
}

bool CopyOneBuffer(const int handle, const int shift, double &value)
{
   double buffer[];
   ArraySetAsSeries(buffer, true);

   if(CopyBuffer(handle, 0, shift, 1, buffer) != 1)
      return false;

   value = buffer[0];
   return true;
}

string BiasText()
{
   int bias = GetTrendBias();

   if(!UseTrendFilter)
      return "Trend filter disabled";

   if(bias == 1)
      return "Bullish";

   if(bias == -1)
      return "Bearish";

   return "Unclear";
}

//+------------------------------------------------------------------+
//| Accounting                                                        |
//+------------------------------------------------------------------+
double ClosedProfitSince(const datetime startTime)
{
   double profit = 0.0;

   if(!HistorySelect(startTime, TimeCurrent()))
      return profit;

   for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = HistoryDealGetTicket(i);
      if(ticket == 0)
         continue;

      if(HistoryDealGetString(ticket, DEAL_SYMBOL) != g_symbol)
         continue;

      if((long)HistoryDealGetInteger(ticket, DEAL_MAGIC) != MagicNumber)
         continue;

      ENUM_DEAL_ENTRY entry = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(ticket, DEAL_ENTRY);

      if(entry == DEAL_ENTRY_OUT || entry == DEAL_ENTRY_OUT_BY)
      {
         profit += HistoryDealGetDouble(ticket, DEAL_PROFIT);
         profit += HistoryDealGetDouble(ticket, DEAL_SWAP);
         profit += HistoryDealGetDouble(ticket, DEAL_COMMISSION);
      }
   }

   return profit;
}

int TradeCountSince(const datetime startTime)
{
   int count = 0;

   if(HistorySelect(startTime, TimeCurrent()))
   {
      ulong positionIds[];

      for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
      {
         ulong ticket = HistoryDealGetTicket(i);
         if(ticket == 0)
            continue;

         if(HistoryDealGetString(ticket, DEAL_SYMBOL) != g_symbol)
            continue;

         if((long)HistoryDealGetInteger(ticket, DEAL_MAGIC) != MagicNumber)
            continue;

         ENUM_DEAL_ENTRY entry = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(ticket, DEAL_ENTRY);

         if(entry == DEAL_ENTRY_OUT || entry == DEAL_ENTRY_OUT_BY)
         {
            ulong positionId = (ulong)HistoryDealGetInteger(ticket, DEAL_POSITION_ID);

            if(!HasUlong(positionIds, positionId))
            {
               int next = ArraySize(positionIds);
               ArrayResize(positionIds, next + 1);
               positionIds[next] = positionId;
               count++;
            }
         }
      }
   }

   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;

      if(IsOwnSelectedPosition() && (datetime)PositionGetInteger(POSITION_TIME) >= startTime)
         count++;
   }

   return count;
}

int ConsecutiveLossesToday()
{
   datetime startTime = DayStart(TimeCurrent());
   int losses = 0;
   ulong checkedPositionIds[];

   if(!HistorySelect(startTime, TimeCurrent()))
      return 0;

   for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = HistoryDealGetTicket(i);
      if(ticket == 0)
         continue;

      if(HistoryDealGetString(ticket, DEAL_SYMBOL) != g_symbol)
         continue;

      if((long)HistoryDealGetInteger(ticket, DEAL_MAGIC) != MagicNumber)
         continue;

      ENUM_DEAL_ENTRY entry = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(ticket, DEAL_ENTRY);
      if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY)
         continue;

      ulong positionId = (ulong)HistoryDealGetInteger(ticket, DEAL_POSITION_ID);
      if(HasUlong(checkedPositionIds, positionId))
         continue;

      int next = ArraySize(checkedPositionIds);
      ArrayResize(checkedPositionIds, next + 1);
      checkedPositionIds[next] = positionId;

      double positionProfit = PositionClosedProfit(positionId, startTime);

      if(positionProfit < 0.0)
         losses++;
      else
         break;
   }

   return losses;
}

double PositionClosedProfit(const ulong positionId, const datetime startTime)
{
   double profit = 0.0;

   if(!HistorySelect(startTime, TimeCurrent()))
      return profit;

   for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = HistoryDealGetTicket(i);
      if(ticket == 0)
         continue;

      if((ulong)HistoryDealGetInteger(ticket, DEAL_POSITION_ID) != positionId)
         continue;

      if(HistoryDealGetString(ticket, DEAL_SYMBOL) != g_symbol)
         continue;

      if((long)HistoryDealGetInteger(ticket, DEAL_MAGIC) != MagicNumber)
         continue;

      profit += HistoryDealGetDouble(ticket, DEAL_PROFIT);
      profit += HistoryDealGetDouble(ticket, DEAL_SWAP);
      profit += HistoryDealGetDouble(ticket, DEAL_COMMISSION);
   }

   return profit;
}

datetime LastClosedTradeTime(const bool lossesOnly)
{
   datetime startTime = WeekStart(TimeCurrent());

   if(!HistorySelect(startTime, TimeCurrent()))
      return 0;

   ulong checkedPositionIds[];

   for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = HistoryDealGetTicket(i);
      if(ticket == 0)
         continue;

      if(HistoryDealGetString(ticket, DEAL_SYMBOL) != g_symbol)
         continue;

      if((long)HistoryDealGetInteger(ticket, DEAL_MAGIC) != MagicNumber)
         continue;

      ENUM_DEAL_ENTRY entry = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(ticket, DEAL_ENTRY);
      if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY)
         continue;

      ulong positionId = (ulong)HistoryDealGetInteger(ticket, DEAL_POSITION_ID);

      if(HasUlong(checkedPositionIds, positionId))
         continue;

      int next = ArraySize(checkedPositionIds);
      ArrayResize(checkedPositionIds, next + 1);
      checkedPositionIds[next] = positionId;

      double profit = PositionClosedProfit(positionId, startTime);

      if(lossesOnly && profit >= 0.0)
         continue;

      return (datetime)HistoryDealGetInteger(ticket, DEAL_TIME);
   }

   return 0;
}

datetime DayStart(const datetime value)
{
   MqlDateTime dt;
   TimeToStruct(value, dt);
   dt.hour = 0;
   dt.min = 0;
   dt.sec = 0;
   return StructToTime(dt);
}

datetime WeekStart(const datetime value)
{
   MqlDateTime dt;
   TimeToStruct(value, dt);
   dt.hour = 0;
   dt.min = 0;
   dt.sec = 0;

   datetime dayStart = StructToTime(dt);
   int dayOfWeek = dt.day_of_week;

   if(dayOfWeek == 0)
      dayOfWeek = 7;

   return dayStart - (datetime)((dayOfWeek - 1) * 86400);
}

bool HasUlong(ulong &items[], const ulong value)
{
   for(int i = ArraySize(items) - 1; i >= 0; i--)
   {
      if(items[i] == value)
         return true;
   }

   return false;
}

//+------------------------------------------------------------------+
//| Dashboard and drawings                                            |
//+------------------------------------------------------------------+
void SetStatus(const string status, const string detail)
{
   g_eaStatus = status;

   if(detail != "")
      g_lastSkipReason = detail;

   if(DebugMode && TalkativeStatus && detail != "")
      Print(EA_NAME, ": ", status, " | ", detail);
}

void UpdateDashboard(const bool force)
{
   if(!ShowChartDashboard)
      return;

   datetime now = TimeCurrent();

   if(!force && DashboardUpdateSeconds > 0 &&
      g_lastDashboardUpdate > 0 && now - g_lastDashboardUpdate < DashboardUpdateSeconds)
      return;

   g_lastDashboardUpdate = now;

   ObjectDelete(0, DASHBOARD_OBJECT);

   if(!ObjectCreate(0, DASHBOARD_OBJECT, OBJ_LABEL, 0, 0, 0))
      return;

   string text = EA_NAME + "\n" +
                 "EA: " + EAEnabledText() + "\n" +
                 "Status: " + g_eaStatus + "\n" +
                 "Doing now: " + TalkativeDoingNow() + "\n" +
                 "First Candle: " + g_lastFirstCandleStatus + "\n" +
                 "Symbol: " + g_symbol + " | Bias: " + BiasText() + "\n" +
                 "Supply: " + BestZoneText(false) + "\n" +
                 "Demand: " + BestZoneText(true) + "\n" +
                 "Spread: " + DoubleToString(CurrentSpreadPoints(), 1) + " pts" +
                 " | Risk: " + DoubleToString(EffectiveRiskPercent(), 2) + "%\n" +
                 "Daily P/L: " + DoubleToString(ClosedProfitSince(DayStart(now)), 2) +
                 " | Weekly P/L: " + DoubleToString(ClosedProfitSince(WeekStart(now)), 2) + "\n" +
                 "Drawdown: " + DoubleToString(CurrentDrawdownPercent(), 2) + "%" +
                 " | Trades today: " + IntegerToString(TradeCountSince(DayStart(now))) +
                 " | Loss streak: " + IntegerToString(ConsecutiveLossesToday()) + "\n" +
                 "Last setup: " + g_lastSetup + "\n" +
                 "Last decision: " + g_lastSkipReason + "\n" +
                 "Trade mgmt: " + g_lastManagementAction;

   ObjectSetInteger(0, DASHBOARD_OBJECT, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, DASHBOARD_OBJECT, OBJPROP_XDISTANCE, 8);
   ObjectSetInteger(0, DASHBOARD_OBJECT, OBJPROP_YDISTANCE, 18);
   ObjectSetInteger(0, DASHBOARD_OBJECT, OBJPROP_FONTSIZE, 9);
   ObjectSetInteger(0, DASHBOARD_OBJECT, OBJPROP_COLOR, clrWhite);
   ObjectSetInteger(0, DASHBOARD_OBJECT, OBJPROP_BACK, false);
   ObjectSetInteger(0, DASHBOARD_OBJECT, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, DASHBOARD_OBJECT, OBJPROP_HIDDEN, true);
   ObjectSetString(0, DASHBOARD_OBJECT, OBJPROP_FONT, "Consolas");
   ObjectSetString(0, DASHBOARD_OBJECT, OBJPROP_TEXT, text);
   ChartRedraw(0);
}

string EAEnabledText()
{
   if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED))
      return "OFF - terminal AutoTrading disabled";

   if(!MQLInfoInteger(MQL_TRADE_ALLOWED))
      return "OFF - EA trading disabled";

   if(!AccountInfoInteger(ACCOUNT_TRADE_ALLOWED))
      return "OFF - account trading disabled";

   if(GlobalVariableCheck(DrawdownLockKey()))
      return "OFF - drawdown lock active";

   return "ON";
}

string TalkativeDoingNow()
{
   if(OwnOpenPositionCount() > 0)
      return "Managing an open Gold position and protecting risk.";

   if(!IsTradingSession())
      return "Waiting for the configured London/New York trading window.";

   if(CurrentSpreadPoints() > MaxSpreadPoints)
      return "Watching spread; it is too high for a clean entry.";

   if(UseFirstCandleFilter)
   {
      string firstCandleDetails = "";
      if(!FirstCandleAllowsSignal(0, firstCandleDetails))
         return firstCandleDetails;
   }

   if(ArraySize(g_zones) <= 0)
      return "Building supply and demand zones from closed candles.";

   return "Waiting for price to retest a valid zone in the First Candle direction.";
}

string BestZoneText(const bool demand)
{
   double price = SymbolInfoDouble(g_symbol, SYMBOL_BID);
   double bestDistance = DBL_MAX;
   int bestIndex = -1;

   for(int i = 0; i < ArraySize(g_zones); i++)
   {
      if(g_zones[i].isDemand != demand)
         continue;

      double mid = (g_zones[i].low + g_zones[i].high) * 0.50;
      double distance = MathAbs(price - mid);

      if(distance < bestDistance)
      {
         bestDistance = distance;
         bestIndex = i;
      }
   }

   if(bestIndex < 0)
      return "None active";

   SupplyDemandZone zone = g_zones[bestIndex];

   return PriceToString(zone.low) + "-" + PriceToString(zone.high) +
          " touches=" + IntegerToString(zone.touches) +
          " " + zone.pattern;
}

void DrawCurrentZones()
{
   DeleteDrawnZones();

   datetime rightTime = TimeCurrent() + (datetime)(PeriodSeconds(ZoneTimeframe) * ZoneForwardBars);

   for(int i = 0; i < ArraySize(g_zones); i++)
   {
      SupplyDemandZone zone = g_zones[i];

      if(!ObjectCreate(0, zone.name, OBJ_RECTANGLE, 0, zone.sourceTime, zone.high, rightTime, zone.low))
         continue;

      ObjectSetInteger(0, zone.name, OBJPROP_COLOR, zone.isDemand ? DemandZoneColor : SupplyZoneColor);
      ObjectSetInteger(0, zone.name, OBJPROP_STYLE, STYLE_SOLID);
      ObjectSetInteger(0, zone.name, OBJPROP_WIDTH, 1);
      ObjectSetInteger(0, zone.name, OBJPROP_BACK, true);
      ObjectSetInteger(0, zone.name, OBJPROP_FILL, true);
      ObjectSetInteger(0, zone.name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, zone.name, OBJPROP_HIDDEN, true);
      ObjectSetString(0, zone.name, OBJPROP_TOOLTIP,
                      (zone.isDemand ? "Demand " : "Supply ") +
                      zone.pattern + " " +
                      TimeToString(zone.sourceTime, TIME_DATE | TIME_MINUTES));
   }

   ChartRedraw(0);
}

void DeleteDrawnZones()
{
   for(int i = ObjectsTotal(0) - 1; i >= 0; i--)
   {
      string name = ObjectName(0, i);

      if(StringFind(name, ZONE_OBJECT_PREFIX) == 0)
         ObjectDelete(0, name);
   }
}

//+------------------------------------------------------------------+
//| Traded-zone memory                                                |
//+------------------------------------------------------------------+
bool ZoneWasTraded(SupplyDemandZone &zone)
{
   string key = ZoneKey(zone);

   for(int i = ArraySize(g_tradedZoneKeys) - 1; i >= 0; i--)
   {
      if(g_tradedZoneKeys[i] == key)
         return true;
   }

   return GlobalVariableCheck(key);
}

void RememberTradedZone(SupplyDemandZone &zone)
{
   string key = ZoneKey(zone);

   if(ZoneWasTraded(zone))
      return;

   int next = ArraySize(g_tradedZoneKeys);
   ArrayResize(g_tradedZoneKeys, next + 1);
   g_tradedZoneKeys[next] = key;
   GlobalVariableSet(key, 1.0);
}

string ZoneKey(SupplyDemandZone &zone)
{
   return EA_NAME + "_ZONE_" +
          IntegerToString((long)MagicNumber) + "_" +
          (zone.isDemand ? "D_" : "S_") +
          IntegerToString((long)zone.sourceTime);
}

//+------------------------------------------------------------------+
//| Symbol and broker helpers                                         |
//+------------------------------------------------------------------+
bool RefreshSymbolInfo()
{
   g_point = SymbolInfoDouble(g_symbol, SYMBOL_POINT);
   g_tickSize = SymbolInfoDouble(g_symbol, SYMBOL_TRADE_TICK_SIZE);
   g_tickValue = SymbolInfoDouble(g_symbol, SYMBOL_TRADE_TICK_VALUE);
   g_minLot = SymbolInfoDouble(g_symbol, SYMBOL_VOLUME_MIN);
   g_maxLot = SymbolInfoDouble(g_symbol, SYMBOL_VOLUME_MAX);
   g_lotStep = SymbolInfoDouble(g_symbol, SYMBOL_VOLUME_STEP);
   g_digits = (int)SymbolInfoInteger(g_symbol, SYMBOL_DIGITS);
   g_stopLevelPoints = (int)SymbolInfoInteger(g_symbol, SYMBOL_TRADE_STOPS_LEVEL);

   if(g_point <= 0.0 || g_tickSize <= 0.0 || g_tickValue <= 0.0 ||
      g_minLot <= 0.0 || g_maxLot <= 0.0 || g_lotStep <= 0.0)
   {
      Print("Invalid symbol info for ", g_symbol, ".");
      return false;
   }

   return true;
}

bool IsGoldSymbol(const string symbol)
{
   string upper = symbol;
   StringToUpper(upper);

   if(StringFind(upper, "XAUUSD") >= 0)
      return true;

   if(StringFind(upper, "GOLD") >= 0)
      return true;

   return false;
}

double EntryATR(const int shift)
{
   double atr[];
   ArraySetAsSeries(atr, true);

   if(CopyBuffer(g_entryAtrHandle, 0, shift, 1, atr) != 1)
      return 0.0;

   return atr[0];
}

double NormalizePrice(const double price)
{
   if(g_tickSize > 0.0)
      return NormalizeDouble(MathRound(price / g_tickSize) * g_tickSize, g_digits);

   return NormalizeDouble(price, g_digits);
}

int VolumeDigits()
{
   int digits = 0;
   double step = g_lotStep;

   while(step > 0.0 && step < 1.0 && digits < 8)
   {
      step *= 10.0;
      digits++;
   }

   return digits;
}

double CurrentSpreadPoints()
{
   MqlTick tick;

   if(!SymbolInfoTick(g_symbol, tick) || g_point <= 0.0)
      return 999999.0;

   return (tick.ask - tick.bid) / g_point;
}

string PriceToString(const double price)
{
   return DoubleToString(price, g_digits);
}

double EffectiveRiskPercent()
{
   double risk = RiskPercentPerTrade;

   if(risk > MaxRiskPercentPerTrade)
      risk = MaxRiskPercentPerTrade;

   return risk;
}

int OwnOpenPositionCount()
{
   int count = 0;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;

      if(IsOwnSelectedPosition())
         count++;
   }

   return count;
}

int AnyGoldPositionCount()
{
   int count = 0;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;

      if(PositionGetString(POSITION_SYMBOL) == g_symbol)
         count++;
   }

   return count;
}

bool IsOwnSelectedPosition()
{
   return (PositionGetString(POSITION_SYMBOL) == g_symbol &&
           (long)PositionGetInteger(POSITION_MAGIC) == MagicNumber);
}

//+------------------------------------------------------------------+
//| Drawdown state                                                    |
//+------------------------------------------------------------------+
void PrepareDrawdownState()
{
   string peakKey = PeakEquityKey();
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);

   if(GlobalVariableCheck(peakKey))
      g_peakEquity = GlobalVariableGet(peakKey);
   else
      g_peakEquity = equity;

   if(equity > g_peakEquity)
      g_peakEquity = equity;

   GlobalVariableSet(peakKey, g_peakEquity);
}

void UpdatePeakEquity()
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);

   if(equity > g_peakEquity)
   {
      g_peakEquity = equity;
      GlobalVariableSet(PeakEquityKey(), g_peakEquity);
   }
}

double CurrentDrawdownPercent()
{
   if(g_peakEquity <= 0.0)
      return 0.0;

   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   return MathMax(0.0, (g_peakEquity - equity) / g_peakEquity * 100.0);
}

string PeakEquityKey()
{
   return EA_NAME + "_PEAK_" +
          IntegerToString((long)AccountInfoInteger(ACCOUNT_LOGIN)) + "_" +
          IntegerToString((long)MagicNumber);
}

string DrawdownLockKey()
{
   return EA_NAME + "_DD_LOCK_" +
          IntegerToString((long)AccountInfoInteger(ACCOUNT_LOGIN)) + "_" +
          IntegerToString((long)MagicNumber);
}

//+------------------------------------------------------------------+
//| Logging                                                           |
//+------------------------------------------------------------------+
void LogTrade(const string action, const string message)
{
   if(DebugMode)
      Print(EA_NAME, " TRADE ", action, ": ", message);

   WriteCsvLine("trade_log.csv", action, message, g_lastSetup, g_lastTradeAction);
}

void LogZone(const string action, SupplyDemandZone &zone, const string message)
{
   if(DebugMode)
      Print(EA_NAME, " ZONE ", action, ": ", message,
            " ", PriceToString(zone.low), "-", PriceToString(zone.high),
            " touches=", zone.touches,
            " departureATR=", DoubleToString(zone.departureAtrRatio, 2));

   WriteCsvLine("zone_log.csv",
                action,
                message,
                zone.pattern,
                PriceToString(zone.low) + "-" + PriceToString(zone.high));
}

void LogGuardrail(const string action, const string message)
{
   if(DebugMode)
      Print(EA_NAME, " GUARDRAIL ", action, ": ", message);

   WriteCsvLine("guardrail_log.csv", action, message, g_eaStatus, g_lastSkipReason);
}

void WriteCsvLine(const string fileName,
                  const string field1,
                  const string field2,
                  const string field3,
                  const string field4)
{
   if(!WriteCsvLogs)
      return;

   string path = LOG_FOLDER + "\\" + fileName;
   int handle = FileOpen(path, FILE_READ | FILE_WRITE | FILE_CSV | FILE_ANSI, ',');

   if(handle == INVALID_HANDLE)
      return;

   bool needsHeader = (FileSize(handle) == 0);
   FileSeek(handle, 0, SEEK_END);

   if(needsHeader)
      FileWrite(handle, "time", "symbol", "field1", "field2", "field3", "field4");

   FileWrite(handle,
             TimeToString(TimeCurrent(), TIME_DATE | TIME_SECONDS),
             g_symbol,
             field1,
             field2,
             field3,
             field4);

   FileClose(handle);
}

//+------------------------------------------------------------------+
//| Input validation                                                  |
//+------------------------------------------------------------------+
bool ValidateInputs()
{
   if(StartingCapitalReference <= 0.0)
   {
      Print("Input error: StartingCapitalReference must be positive.");
      return false;
   }

   if(BaseMinCandles < 1 || BaseMaxCandles < BaseMinCandles)
   {
      Print("Input error: base candle limits are invalid.");
      return false;
   }

   if(BaseMaxBodyPercent <= 0.0 || BaseMaxBodyPercent >= 100.0 ||
      BaseMaxRangeATR <= 0.0 || DepartureATRMultiplier <= 0.0 ||
      MaxZoneWidthATR <= 0.0)
   {
      Print("Input error: zone detection ATR/body settings are invalid.");
      return false;
   }

   if(StructureBreakLookback < 1 || ZoneLookbackBars < 50 || MaxZonesPerSide < 1)
   {
      Print("Input error: zone lookback settings are invalid.");
      return false;
   }

   if(MinimumZoneScore < 0 || MinimumZoneScore > 100)
   {
      Print("Input error: MinimumZoneScore must be 0 to 100.");
      return false;
   }

   if(FastEMA < 1 || SlowEMA < 1 || FastEMA == SlowEMA)
   {
      Print("Input error: EMA values must be positive and different.");
      return false;
   }

   if(RiskPercentPerTrade <= 0.0 || MaxRiskPercentPerTrade <= 0.0 ||
      RiskPercentPerTrade > MaxRiskPercentPerTrade)
   {
      Print("Input error: risk percent inputs are invalid.");
      return false;
   }

   if(MaxOpenTrades < 1 || MaxTradesPerDay < 0 || MaxConsecutiveLossesPerDay < 0)
   {
      Print("Input error: trade count guardrails are invalid.");
      return false;
   }

   if(DailyLossLimitPercent < 0.0 || WeeklyLossLimitPercent < 0.0 ||
      MaxEquityDrawdownPercent < 0.0 || DailyProfitTargetPercent < 0.0 ||
      WeeklyProfitTargetPercent < 0.0)
   {
      Print("Input error: percent guardrails cannot be negative.");
      return false;
   }

   if(ATRPeriod < 1 || StopATRBuffer < 0.0 || MaxStopDistanceATR <= 0.0)
   {
      Print("Input error: ATR/stop settings are invalid.");
      return false;
   }

   if(MinimumRewardRisk <= 0.0 || AggressiveRewardRisk < MinimumRewardRisk ||
      TP1_R <= 0.0 || TP2_R < TP1_R)
   {
      Print("Input error: reward/risk inputs are invalid.");
      return false;
   }

   if(TP1_ClosePercent <= 0.0 || TP1_ClosePercent >= 100.0 ||
      RunnerClosePercent < 0.0 || RunnerClosePercent >= 100.0)
   {
      Print("Input error: partial close settings are invalid.");
      return false;
   }

   if(MaxSpreadPoints < 0 || MaxSlippagePoints < 0 ||
      MinATRMultiplierForVolatility < 0.0 || MaxATRMultiplierForVolatility <= 0.0)
   {
      Print("Input error: execution guardrail settings are invalid.");
      return false;
   }

   if(TradeStartHour < 0 || TradeStartHour > 23 ||
      TradeEndHour < 0 || TradeEndHour > 23 ||
      LondonStartHour < 0 || LondonStartHour > 23 ||
      LondonEndHour < 0 || LondonEndHour > 23 ||
      NewYorkStartHour < 0 || NewYorkStartHour > 23 ||
      NewYorkEndHour < 0 || NewYorkEndHour > 23 ||
      AvoidRolloverStartHour < 0 || AvoidRolloverStartHour > 23 ||
      AvoidRolloverEndHour < 0 || AvoidRolloverEndHour > 23)
   {
      Print("Input error: session hours must be 0 to 23.");
      return false;
   }

   if(FirstCandleMinBodyPercent < 0.0 || FirstCandleMinBodyPercent > 100.0 ||
      FirstCandleMinRangeATR < 0.0 || FirstCandleMaxRangeATR <= 0.0 ||
      FirstCandleMinRangeATR > FirstCandleMaxRangeATR)
   {
      Print("Input error: First Candle body and ATR range settings are invalid.");
      return false;
   }

   if(CooldownAfterLossMinutes < 0 || CooldownAfterTradeCloseMinutes < 0 ||
      AvoidNewsMinutesBefore < 0 || AvoidNewsMinutesAfter < 0)
   {
      Print("Input error: cooldown/news minutes cannot be negative.");
      return false;
   }

   return true;
}
//+------------------------------------------------------------------+
