unit uMainSpeedometer;

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.JSON,
  System.Sensors, System.Sensors.Components, System.Net.HttpClient,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Dialogs,
  FMX.Controls.Presentation, FMX.StdCtrls, FMX.Layouts,
  uTelemetryStorage;

type
  TfrmSpeedometer = class(TForm)
    locSensor: TLocationSensor;
    tmrWeather: TTimer;
    layRoot: TLayout;
    lblSpeedValue: TLabel;
    lblSpeedUnit: TLabel;
    lblTripDistance: TLabel;
    lblStats: TLabel;
    lblTemp: TLabel;
    btnRefreshWeather: TButton;
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure locSensorLocationChanged(Sender: TObject; const OldLocation, NewLocation: TLocationCoord2D);
    procedure tmrWeatherTimer(Sender: TObject);
    procedure btnRefreshWeatherClick(Sender: TObject);
  private
    FTripDistanceKm: Double;
    FStats: TTelemetryStats;
    FHasPrevCoord: Boolean;
    FPrevCoord: TLocationCoord2D;
    procedure ApplyRedTheme;
    procedure RefreshUI(ACurrentSpeedKmh: Integer);
    procedure FetchTemperature;
    function HaversineKm(const A, B: TLocationCoord2D): Double;
  public
  end;

var
  frmSpeedometer: TfrmSpeedometer;

implementation

{$R *.fmx}

const
  ACCUWEATHER_API_KEY = 'CHANGE_ME_ACCUWEATHER_KEY';
  ACCUWEATHER_LOCATION_KEY = '33308';
  LATITUDE_STR = '-16.5000';
  LONGITUDE_STR = '-68.1500';

procedure TfrmSpeedometer.ApplyRedTheme;
const
  RED_COLOR = $FFFF1E1E;
begin
  lblSpeedValue.TextSettings.FontColor := RED_COLOR;
  lblSpeedUnit.TextSettings.FontColor := RED_COLOR;
  lblTripDistance.TextSettings.FontColor := RED_COLOR;
  lblStats.TextSettings.FontColor := RED_COLOR;
  lblTemp.TextSettings.FontColor := RED_COLOR;
end;

function TfrmSpeedometer.HaversineKm(const A, B: TLocationCoord2D): Double;
const
  R = 6371.0;
var
  dLat, dLon, lat1, lat2, h: Double;
begin
  lat1 := A.Latitude * Pi / 180.0;
  lat2 := B.Latitude * Pi / 180.0;
  dLat := (B.Latitude - A.Latitude) * Pi / 180.0;
  dLon := (B.Longitude - A.Longitude) * Pi / 180.0;
  h := Sin(dLat / 2) * Sin(dLat / 2) + Cos(lat1) * Cos(lat2) * Sin(dLon / 2) * Sin(dLon / 2);
  Result := 2 * R * ArcSin(Sqrt(h));
end;

procedure TfrmSpeedometer.RefreshUI(ACurrentSpeedKmh: Integer);
begin
  lblSpeedValue.Text := IntToStr(ACurrentSpeedKmh);
  lblTripDistance.Text := Format('Viaje: %.2f km', [FTripDistanceKm]);
  lblStats.Text := Format('Total: %.2f km | Max: %d | Min: %d | Prom: %d km/h', [
    FStats.TotalDistanceKm,
    FStats.MaxSpeedKmh,
    FStats.MinSpeedKmh,
    Round(FStats.AvgSpeedKmh)
  ]);
end;

procedure TTelemetryFetchFallback;
begin
end;

procedure TfrmSpeedometer.FetchTemperature;
var
  Http: THTTPClient;
  Resp: IHTTPResponse;
  Url, JsonStr: string;
  Arr: TJSONArray;
  Obj, TempObj, MetricObj: TJSONObject;
  TempC: Double;
begin
  Http := THTTPClient.Create;
  try
    Http.ConnectionTimeout := 8000;
    Http.ResponseTimeout := 8000;
    try
      if (ACCUWEATHER_API_KEY <> '') and (ACCUWEATHER_API_KEY <> 'CHANGE_ME_ACCUWEATHER_KEY') then
      begin
        Url := Format(
          'https://dataservice.accuweather.com/currentconditions/v1/%s?apikey=%s&metric=true',
          [ACCUWEATHER_LOCATION_KEY, ACCUWEATHER_API_KEY]
        );
        Resp := Http.Get(Url);
        Arr := TJSONObject.ParseJSONValue(Resp.ContentAsString) as TJSONArray;
        if (Arr <> nil) and (Arr.Count > 0) then
        try
          Obj := Arr.Items[0] as TJSONObject;
          TempObj := Obj.GetValue<TJSONObject>('Temperature');
          MetricObj := TempObj.GetValue<TJSONObject>('Metric');
          TempC := MetricObj.GetValue<Double>('Value');
          lblTemp.Text := Format('Temp (AccuWeather): %.1f °C', [TempC]);
          Exit;
        finally
          Arr.Free;
        end;
      end;

      // Fallback gratuito sin API key: Open-Meteo
      Url := Format(
        'https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s&current=temperature_2m',
        [LATITUDE_STR, LONGITUDE_STR]
      );
      JsonStr := Http.Get(Url).ContentAsString;
      Obj := TJSONObject.ParseJSONValue(JsonStr) as TJSONObject;
      if Obj <> nil then
      try
        TempC := Obj.GetValue<TJSONObject>('current').GetValue<Double>('temperature_2m');
        lblTemp.Text := Format('Temp (Open-Meteo): %.1f °C', [TempC]);
      finally
        Obj.Free;
      end;
    except
      lblTemp.Text := 'Temp: N/D';
    end;
  finally
    Http.Free;
  end;
end;

procedure TfrmSpeedometer.FormCreate(Sender: TObject);
begin
  FTripDistanceKm := 0.0;
  FHasPrevCoord := False;
  FStats := TTelemetryStorage.LoadStats;
  ApplyRedTheme;
  RefreshUI(0);
  FetchTemperature;
  tmrWeather.Interval := 600000; // cada 10 minutos
  tmrWeather.Enabled := True;
  locSensor.Active := True;
end;

procedure TfrmSpeedometer.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  locSensor.Active := False;
  FTripDistanceKm := 0.0; // reinicia viaje al cerrar
  TTelemetryStorage.SaveStats(FStats);
end;

procedure TfrmSpeedometer.locSensorLocationChanged(Sender: TObject;
  const OldLocation, NewLocation: TLocationCoord2D);
var
  DeltaKm: Double;
  SpeedKmh: Integer;
begin
  DeltaKm := 0.0;
  if FHasPrevCoord then
  begin
    DeltaKm := HaversineKm(FPrevCoord, NewLocation);
    if DeltaKm < 0.002 then
      DeltaKm := 0.0; // filtra deriva GPS estática
    FTripDistanceKm := FTripDistanceKm + DeltaKm;
  end;
  FPrevCoord := NewLocation;
  FHasPrevCoord := True;

  if locSensor.Sensor.Speed > 0 then
    SpeedKmh := Round(locSensor.Sensor.Speed * 3.6) // m/s -> km/h entero
  else
    SpeedKmh := 0;

  FStats := TTelemetryStorage.RecordSample(FStats, SpeedKmh, DeltaKm);
  RefreshUI(SpeedKmh);
end;

procedure TfrmSpeedometer.tmrWeatherTimer(Sender: TObject);
begin
  FetchTemperature;
end;

procedure TfrmSpeedometer.btnRefreshWeatherClick(Sender: TObject);
begin
  FetchTemperature;
end;

end.
