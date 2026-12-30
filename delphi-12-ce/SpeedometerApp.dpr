program SpeedometerApp;

uses
  System.StartUpCopy,
  FMX.Forms,
  uMainSpeedometer in 'uMainSpeedometer.pas' {frmSpeedometer},
  uTelemetryStorage in 'uTelemetryStorage.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TfrmSpeedometer, frmSpeedometer);
  Application.Run;
end.
