unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, Menus;

type

  { TForm1 }

  TForm1 = class(TForm)
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    Separator1: TMenuItem;
    PopupMenu1: TPopupMenu;
    Separator2: TMenuItem;
    Timer1: TTimer;
    TrayIcon1: TTrayIcon;
    procedure FormCreate(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure MenuItem3Click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure TrayIcon1DblClick(Sender: TObject);
  private
    lastChecked :TDateTime;
    procedure GetBalance;
    function MakeCaption(ls, tail :string) :string;
    procedure SetCaptions(ls, tail :string);
    procedure DrawBigLetter(ACanvas: TCanvas; AWidth, AHeight: Integer; const ALetter: string; ABackColor, ATextColor: TColor; AFontName: string = 'Arial');
    procedure SetIcon(BgColor :TColor);
  public

  end;

var
  Form1: TForm1;

implementation
uses fphttpclient, OpenSSLSockets, RegExpr, Math, DateUtils, Unit2;

const CaptFormat = 'Баланс ЛС%s Игра-сервис%s';
{$R *.lfm}

{ TForm1 }

procedure TForm1.MenuItem3Click(Sender: TObject);
begin
  Form1.CLose
end;

procedure TForm1.Timer1Timer(Sender: TObject);
begin
  if (MinuteOf(Now)=0) or (Now-lastChecked>=1/24) then GetBalance
end;

procedure TForm1.TrayIcon1DblClick(Sender: TObject);
begin
  GetBalance
end;

procedure TForm1.MenuItem1Click(Sender: TObject);
begin
  GetBalance
end;

procedure TForm1.MenuItem2Click(Sender: TObject);
begin
  Form2.ShowModal
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  SetCaptions('', ' неизвестен');
  SetIcon(clGray);
  lastChecked:=0
end;

function TForm1.MakeCaption(ls, tail :string) :string;
begin
  Result:=Format(CaptFormat, [ls, tail])
end;

procedure TForm1.SetCaptions(ls, tail :string);
var Capt :string;
begin
  Capt:=MakeCaption(ls, tail);
  MenuItem1.Caption:=Capt;
  TrayIcon1.Hint:=Capt
end;

procedure TForm1.DrawBigLetter(ACanvas: TCanvas; AWidth, AHeight: Integer;
  const ALetter: string; ABackColor, ATextColor: TColor;
  AFontName: string = 'Arial');
var
  TW, TH: Integer;
  Scale: Double;
  i: Integer;
  X, Y: Integer;
begin
  // === 1. Зелёный фон ===
  ACanvas.Brush.Color := ABackColor;
  ACanvas.Brush.Style := bsSolid;
  ACanvas.FillRect(0, 0, AWidth, AHeight);

  // === 2. Базовые настройки шрифта ===
  ACanvas.Font.Name  := AFontName;
  ACanvas.Font.Style := [fsBold];
  ACanvas.Font.Color := ATextColor;
  ACanvas.Font.Size  := 100;         // стартовый размер для замера

  // === 3. Подбираем размер шрифта под канву (3 итерации) ===
  for i := 1 to 3 do
  begin
    TW := ACanvas.TextWidth(ALetter);
    TH := ACanvas.TextHeight(ALetter);
    if (TW = 0) or (TH = 0) then Break;

    Scale := Min(AWidth / TW, AHeight / TH);
    ACanvas.Font.Size := Round(ACanvas.Font.Size * Scale);
  end;

  // === 4. Центрируем и выводим ===
  TW := ACanvas.TextWidth(ALetter);
  TH := ACanvas.TextHeight(ALetter);
  X := (AWidth  - TW) div 2;
  Y := (AHeight - TH) div 2;

  ACanvas.Brush.Style := bsClear;    // без заливки под текстом
  ACanvas.TextOut(X, Y, ALetter);
end;

procedure TForm1.SetIcon(BgColor :TColor);
var
  B :TBitMap;
begin
  B:=TBitMap.Create; B.SetSize(32, 32);
  DrawBigLetter(B.Canvas, 32, 32, 'G', BgColor, clBlack);
  TrayIcon1.Icon.Assign(B);
  B.SaveToFile('icon');
end;

procedure TForm1.GetBalance;
var
  HTTPClient: TFPHttpClient;
  Response: string;
  re :TRegExpr;
  sb :string;
  bl :double;
  FS :TFormatSettings;
  ls :string;
begin
  HTTPClient := TFPHttpClient.Create(nil);
  try
    Response := HTTPClient.Get('https://www.g-service.ru');
    re:=TRegExpr.Create;
    re.Expression:='text_balance.*?([\-\.\d]+)';
    if re.Exec(Response) then begin
      sb:=re.Match[1];
      re.Expression:='balance-text.*?\s(\d+)';
      if re.Exec(Response) then ls:=re.Match[1] else ls:='';
      SetCaptions(' '+ls, ' на '+DateTimeToStr(Now)+': '+sb+'р');
      FS:=DefaultFormatSettings;
      FS.DecimalSeparator:='.'; FS.ThousandSeparator:=#0;
      bl:=StrToFloat(sb, FS);
      if bl<=50 then begin SetIcon(clRed); ShowMessage(MakeCaption(' '+ls, ' плохой какой-то ('+sb+'р)')) end
      else SetIcon(clGreen) end;
    lastChecked:=Now;
    re.Free
  finally
    HTTPClient.Free;
  end;
end;

end.

