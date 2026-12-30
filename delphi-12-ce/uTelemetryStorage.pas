unit uTelemetryStorage;

interface

uses
  System.SysUtils, System.IOUtils, System.JSON;

type
  TTelemetryStats = record
    TotalDistanceKm: Double;
    MaxSpeedKmh: Integer;
    MinSpeedKmh: Integer;
    AvgSpeedKmh: Double;
    SampleCount: Int64;
    SpeedSum: Int64;
  end;

  TTelemetryStorage = class
  public
    class function GetStatsFilePath: string;
    class function LoadStats: TTelemetryStats;
    class procedure SaveStats(const AStats: TTelemetryStats);
    class function RecordSample(const AStats: TTelemetryStats; ASpeedKmh: Integer; ADeltaKm: Double): TTelemetryStats;
  end;

implementation

class function TTelemetryStorage.GetStatsFilePath: string;
begin
  Result := TPath.Combine(TPath.GetDocumentsPath, 'telemetry_stats.json');
end;

class function TTelemetryStorage.LoadStats: TTelemetryStats;
var
  JsonText: string;
  Obj: TJSONObject;
begin
  Result.TotalDistanceKm := 0;
  Result.MaxSpeedKmh := 0;
  Result.MinSpeedKmh := 0;
  Result.AvgSpeedKmh := 0;
  Result.SampleCount := 0;
  Result.SpeedSum := 0;

  if not TFile.Exists(GetStatsFilePath) then
    Exit;

  JsonText := TFile.ReadAllText(GetStatsFilePath, TEncoding.UTF8);
  Obj := TJSONObject.ParseJSONValue(JsonText) as TJSONObject;
  if Obj = nil then
    Exit;

  try
    Result.TotalDistanceKm := Obj.GetValue<Double>('total_distance_km', 0);
    Result.MaxSpeedKmh := Obj.GetValue<Integer>('max_speed_kmh', 0);
    Result.MinSpeedKmh := Obj.GetValue<Integer>('min_speed_kmh', 0);
    Result.AvgSpeedKmh := Obj.GetValue<Double>('avg_speed_kmh', 0);
    Result.SampleCount := Obj.GetValue<Int64>('sample_count', 0);
    Result.SpeedSum := Obj.GetValue<Int64>('speed_sum', 0);
  finally
    Obj.Free;
  end;
end;

class procedure TTelemetryStorage.SaveStats(const AStats: TTelemetryStats);
var
  Obj: TJSONObject;
begin
  Obj := TJSONObject.Create;
  try
    Obj.AddPair('total_distance_km', TJSONNumber.Create(AStats.TotalDistanceKm));
    Obj.AddPair('max_speed_kmh', TJSONNumber.Create(AStats.MaxSpeedKmh));
    Obj.AddPair('min_speed_kmh', TJSONNumber.Create(AStats.MinSpeedKmh));
    Obj.AddPair('avg_speed_kmh', TJSONNumber.Create(AStats.AvgSpeedKmh));
    Obj.AddPair('sample_count', TJSONNumber.Create(AStats.SampleCount));
    Obj.AddPair('speed_sum', TJSONNumber.Create(AStats.SpeedSum));
    TFile.WriteAllText(GetStatsFilePath, Obj.Format(2), TEncoding.UTF8);
  finally
    Obj.Free;
  end;
end;

class function TTelemetryStorage.RecordSample(const AStats: TTelemetryStats;
  ASpeedKmh: Integer; ADeltaKm: Double): TTelemetryStats;
begin
  Result := AStats;
  if ADeltaKm > 0 then
    Result.TotalDistanceKm := Result.TotalDistanceKm + ADeltaKm;

  if ASpeedKmh > 0 then
  begin
    Inc(Result.SampleCount);
    Result.SpeedSum := Result.SpeedSum + ASpeedKmh;
    if ASpeedKmh > Result.MaxSpeedKmh then
      Result.MaxSpeedKmh := ASpeedKmh;
    if (Result.MinSpeedKmh = 0) or (ASpeedKmh < Result.MinSpeedKmh) then
      Result.MinSpeedKmh := ASpeedKmh;
    Result.AvgSpeedKmh := Result.SpeedSum / Result.SampleCount;
  end;
end;

end.
