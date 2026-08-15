unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, Math;

type

  { TForm1 }

  TForm1 = class(TForm)
    Timer1: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormKeyPress(Sender: TObject; var Key: char);
    procedure Timer1Timer(Sender: TObject);
  private

  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}
CONST
  TBSfiles: ARRAY of STRING =
    (
      'BEDROCK','BOOK1','BOOK2','BOOK4','BOOK20','CHUNK','CRCT','INT',
      'MAZESHADOW','NAMETAG','NETHER','NIW','NULL','NULLBOOK','RAMBASE',
      'RAMCHEST','REVUXOR','RNDSTRUCT','ROTINHELL','SIL_HE','SILUET',
      'SPECTRO','STRUCT','TBE','TORTURE','TUNNEL','WRLD2CLAN'
    );
TYPE
  TStringField = ARRAY OF String;
VAR
  TBSlog:TStringField;
  TBScnt:BYTE;
  TBSeffect:CHAR;

  path:STRING;

//TBS===========================================================================
{PROCEDURE WriteToBox;
VAR buffer:STRING;
    i:BYTE;
BEGIN
  Form1.ListBox1.Items.Clear;
  Form1.ListBox1.Items.Append('===============');
  FOR i:= 0 TO Length(TBSlog)-1 DO BEGIN
    Form1.ListBox1.Items.Append(IntToStr(i)+' - '+TBSlog[i]);
  end;
  Form1.ListBox1.Items.Append('===============');
end;}

function GetPixelColorFast24(X, Y: Integer;Bitmap: TBitmap): TColor;       //CHAT-GPT CODE BEGIN
type
  PRGBTriple = ^TRGBTriple;
  TRGBTriple = packed record
    B, G, R: Byte;
  end;
var
  Row: PRGBTriple;
begin
  // Directly read from memory
  Row := Bitmap.ScanLine[Y];
  Inc(Row, X);
  Result := RGBToColor(Row^.R, Row^.G, Row^.B);
end;                                                                       //CHAT-GPT CODE END this is the only chatgpt code btw

FUNCTION StepDelta(step,maxstep:CARDINAL;rnd:BYTE):BYTE;
CONST
  maxd = 50;
  mind = 3  ;

  ncol = 25 ;
  switchpoint = 1/5;
VAR
  buffer:BYTE;
BEGIN
  IF TBSeffect IN ['1','2','3','4','5','6']
    THEN buffer:=StrToInt(TBSeffect)-1
    ELSE buffer:=rnd;

  CASE buffer OF

 0:  //linear step down to zero until switchpoint, then fine pixels
     IF step/maxstep < switchpoint
       THEN Result:= Ceil(ncol-ncol*step/switchpoint/maxstep)*maxd DIV ncol
       ELSE Result:= mind;

 1:  //exponential decay: splotchy to fine. VERY splotchy
     Result:= round(Power(0.99,step)*maxd)+mind;

 2:  //polynomial decay: splotchy to fine. quite splotchy
     Result:= round(sqr(maxd)/(step+maxd))+mind;

 3:  //polynomial decay: splotchy to fine. only a few times splotchy, then very fine
     Result:= round(maxd/(step+1))+mind;

 4:  //linear decay: big to small. effect of getting more detail is nice, but no detail...
     Result:= round((1-step/maxstep)*maxd)+mind;

ELSE //constant: fine detail, max detail.
     Result:= mind;
  end;
end;


PROCEDURE TBSImageDisplay(const filename:STRING);
VAR bitmap:TBitmap;
    rnd,delta:BYTE;
    i:CARDINAL;
    x,y: INTEGER;
BEGIN
//Prepare bitmap image (.bmp)
  bitmap := TBitmap.Create;
  bitmap.LoadFromFile(path + filename);
  bitmap.PixelFormat:= pf24bit;

//refresh, "delete" previous "image"
 {Form1.Canvas.Refresh;}
 {Form1.Refresh;}

//put big pixels on the screen
  rnd:=Random(6);
  IF TBSeffect IN ['1','2','3','4','5','6']
    THEN Form1.Caption:=Form1.Caption+'     ! PROCESSING with ' + TBSeffect + ' !'
    ELSE Form1.Caption:=Form1.Caption+'     ! PROCESSING with ' + IntToStr(rnd+1) + ' !';

  FOR i:= 0 TO (Form1.Width*500) DO
    BEGIN
//Random coordinates
      x:=Random(Form1.Width);
      y:=Random(Form1.Height);

//get pixel color
      Form1.Canvas.Brush.Color:=GetPixelColorFast24(round(bitmap.Width*x/Form1.Width),round(bitmap.height*y/Form1.Height),bitmap);
      Form1.Canvas.Pen.Color:=Form1.Canvas.Brush.Color;

//draw big pixel
      delta:=StepDelta(i,Form1.Width*500,rnd) DIV 2;
      Form1.Canvas.Rectangle(x-delta,y-delta,x+delta,y+delta);
    end;

//deallocate bitmap information
  bitmap.Free;

end;

PROCEDURE DelayPerLevel(level,maxlevel:INTEGER);
VAR i,num:INTEGER;
BEGIN
  num:=round(Power(2,maxlevel-level))-2;
  FOR i:=1 TO num DO Application.ProcessMessages;
end;

PROCEDURE TBSGridDisplay(const filename:STRING);
VAR bitmap:TBitmap;
    x,y,level,maxiter: INTEGER;
BEGIN
//Prepare bitmap image (.bmp)
  bitmap := TBitmap.Create;
  bitmap.LoadFromFile(path + filename);
  bitmap.PixelFormat:= pf24bit;

//refresh, "delete" previous "image"
 {Form1.Canvas.Refresh;}
 {Form1.Refresh;}

//put big pixels on the screen
  maxiter:=round(Log2(Max(bitmap.Height,bitmap.Width))-0.5);
  FOR level:= 0 TO maxiter DO
  FOR y:=0 TO round(Power(2,level))-1 DO
  BEGIN
    Form1.Canvas.Pen.Color:=clRed;
    Form1.Canvas.Line(0,round((y+1)*Form1.Height/Power(2,level))+1,Form1.Width,round((y+1)*Form1.Height/Power(2,level))+1);
    FOR x:=0 TO round(Power(2,level))-1 DO
    BEGIN
//get midpoint pixel color
      Form1.Canvas.Brush.Color:=GetPixelColorFast24(round(bitmap.Width*(2*x+1)/(Power(2,level+1))),round(bitmap.height*(2*y+1)/(Power(2,level+1))),bitmap);
      Form1.Canvas.Pen.Color:=Form1.Canvas.Brush.Color;
//draw rectangle
      DelayPerLevel(level,maxiter);
      Form1.Canvas.Rectangle(round(x*Form1.Width/Power(2,level)),round(y*Form1.Height/Power(2,level)),round((x+1)*Form1.Width/Power(2,level)),round((y+1)*Form1.Height/Power(2,level)));
    end;
  end;

//deallocate bitmap information
  bitmap.Free;

end;

PROCEDURE AddElementToSTRINGList(element,emptyelement:STRING;List:TStringField);
VAR i,position:BYTE;
BEGIN
  FOR i := (Length(List)-1) DOWNTO 0 DO IF (List[i]=emptyelement) THEN position:=i;
  List[position]:=element;
end;

FUNCTION CheckInList(element:STRING;List:TStringField):BOOLEAN;
VAR i:BYTE;
    buffer:BOOLEAN;
BEGIN
  buffer:=FALSE;
  FOR i := 0 TO (Length(List)-1) DO buffer:=(buffer OR (element = List[i]));
  //Form1.Label1.Caption:=BoolToStr(buffer);
  Result:=buffer;
end;

PROCEDURE TBSRandomDisplay;
VAR rndname:STRING;
    buffercnt,j,position:BYTE;
BEGIN
  Form1.Refresh;
  buffercnt:=TBScnt;
  rndname:=TBSfiles[Random(Length(TBSfiles))];
  IF (NOT (CheckInList(rndname,TBSlog))) THEN
    BEGIN
      AddElementToSTRINGList(rndname,'000',TBSlog);
      {FOR j := (Length(TBSlog)-1) DOWNTO 0 DO BEGIN IF (TBSlog[j]='000') THEN position:=j; END;
      TBSlog[position]:=rndname;}
      buffercnt:=buffercnt+1;
      //TBScnt:=TBScnt+1;
    end;
  TBSImageDisplay(rndname + '.bmp');
  TBScnt:=buffercnt;
  //WriteToBox;
end;

PROCEDURE TBSRandomGridDisplay;
VAR rndname:STRING;
BEGIN
  Form1.Refresh;
  rndname:=TBSfiles[Random(Length(TBSfiles))];
  TBSGridDisplay(rndname + '.bmp');
  //TBSGridDisplay('SIL_HE.bmp');
end;

PROCEDURE InitializeTBSVARs;
VAR i,buff:BYTE;
BEGIN
  buff:=Length(TBSfiles);
  SetLength(TBSlog,buff);
  FOR i:= 0 TO (buff-1) DO TBSlog[i]:='000';
  TBScnt:=0;
  TBSeffect:='0';
end;

//visual========================================================================
Procedure colorvisual;
VAR i,j:INTEGER;
    maxd:EXTENDED;
BEGIN
  maxd:= sqrt(sqr(Form1.Width) + sqr(Form1.Height));
  FOR i:= 0 TO Form1.Width DO
    FOR j:= 0 TO Form1.Height DO Form1.Canvas.Pixels[i,j]:=round(sqrt(sqr(i)+sqr(j))/maxd*clWhite);
end;

//bread=========================================================================
PROCEDURE DrawCircle (x,y,rad:WORD; clCircle,clFill:TColor; CAN:TCanvas);
BEGIN
  CAN.Brush.Color:=clCircle;
  CAN.Pen.Color:=clCircle;
  CAN.EllipseC(x,y,rad,rad);
  CAN.Brush.Color:=clFill;
  CAN.Pen.Color:=clFill;
  CAN.EllipseC(x,y,round(rad*0.75),round(rad*0.75));
end;

PROCEDURE DrawMatrix (step,width,height:INTEGER; clCir,clFil:TColor; CAN:Tcanvas);
VAR i,j:BYTE;
    offx,offy,xstep,ystep:WORD;
BEGIN
  offx:=round(width/step/2);
  offy:=round(height/step/2);

  FOR i:= 1 TO step DO
    BEGIN
      xstep:=round(width*i/step-offx);
      FOR j:= 1 TO step DO
        BEGIN
          ystep:=round(height*j/step-offy);
          DrawCircle(xstep,ystep,round(height/(step*4)),clCir,clFil,CAN);
        end;
    end;

end;

procedure DrawFract (width,height:INTEGER; clouter,clinner:TColor; CAN:Tcanvas);
VAR i:BYTE;
BEGIN
  FOR i:= 100 DOWNTO 1 DO DrawMatrix(i,width,height,clouter,clinner,CAN);
end;

//etc===========================================================================
PROCEDURE DoCaptionRefresh(toggle:Boolean;imgcount:BYTE;effect:CHAR);
CONST space1 = ' ';
      space6 = '      ';
VAR buffer:STRING;
BEGIN
  IF toggle THEN buffer:='[c] Clear    [v] goofy    [b] Bread Fractal!    [n] Loop Toggle  (LOOP - ON )    [t] TBS Images  ('
            ELSE buffer:='[c] Clear    [v] goofy    [b] Bread Fractal!    [n] Loop Toggle  (LOOP - OFF)    [t] TBS Images  (';
  IF imgcount<10 THEN buffer:=buffer+space1+IntToStr(imgcount)+'/27)    [1/2/3/4/5/6] FORCE effect  (current effect:'
                 ELSE buffer:=buffer    +   IntToStr(imgcount)+'/27)    [1/2/3/4/5/6] FORCE effect  (current effect:';
  IF effect='0' THEN buffer:=buffer+space1+'random)    [0] set effect random   [any other key] Close!'
                ELSE buffer:=buffer+space6+effect+space6+')    [0] set effect random   [any other key] Close!';
  Form1.Caption:=buffer;
//'[c] Clear    [v] goofy    [b] Bread Fractal!    [n] Loop Toggle  (LOOP - OFF)    [t] TBS Images  ( 0/28)    [1/2/3/4/5/6] FORCE effect  (current effect: random)    [0] set effect random   [any other key] Close!'
//'[c] Clear    [v] goofy    [b] Bread Fractal!    [n] Loop Toggle  (LOOP - ON )    [t] TBS Images  (11/28)    [1/2/3/4/5/6] FORCE effect  (current effect:      1      )    [0] set effect random   [any other key] Close!'
end;

{ TForm1 }

procedure TForm1.FormCreate(Sender: TObject);
begin
  Randomize;
  DoCaptionRefresh(FALSE,0,'0');
  Form1.WindowState:=wsMaximized;
  Form1.Color:=clBlack;
  InitializeTBSVARs;
  IF NOT FileExists('void') THEN CreateDir('void');
  path:=ExtractFilePath(ParamStr(0))+'void\';
end;

procedure TForm1.FormKeyPress(Sender: TObject; var Key: char);
begin
  //Form1.ListBox1.Visible:=FALSE;
  CASE Key of
  'c':  Form1.Refresh;
  'v':  colorvisual;
  'b':  DrawFract(Form1.Width,Form1.Height,Random(clWhite+1),Random(clWhite+1),Form1.Canvas);
  'n':  Form1.Timer1.Enabled:=NOT(Form1.Timer1.Enabled);
  't':  TBSRandomDisplay;
  '1','2','3','4','5','6','0':  TBSeffect:=Key;
  'g':  TBSRandomGridDisplay;
  ELSE BEGIN
         {Form1.Timer1.Enabled:=FALSE;
         Form1.IMGCircuit.Visible:= TRUE;

         MessageDlg('OpenGL Error','1282 (Invalid operation)',mtCustom,[mbOK],0);
         TBSImageDisplay('NETHER.bmp');
         MessageDlg('OpenGL Error','1282 (Invalid operation)',mtCustom,[mbOK],0);
         TBSImageDisplay('THENETHER.bmp');
         MessageDlg('OpenGL Error','1282 (Invalid operation)',mtCustom,[mbOK],0);
         TBSImageDisplay('SIL_HE.bmp');
         MessageDlg('OpenGL Error','   0 (Here I am.)',mtCustom,[mbOK],0);

         Application.ProcessMessages;
         Sleep(4000);
         Application.ProcessMessages;}

         Form1.Close;

       end;
  end;
  IF NOT (Key = 'n') THEN Form1.Timer1.Enabled:=FALSE;
  DoCaptionRefresh(Form1.Timer1.Enabled,TBScnt,TBSeffect);
  //Form1.Label1.Caption:=IntTostr(TBScnt);
  //Form1.ListBox1.Visible:=TRUE;
end;

procedure TForm1.Timer1Timer(Sender: TObject);
begin
  Form1.Refresh;
  DrawFract(Form1.Width,Form1.Height,Random(clWhite+1),Random(clWhite+1),Form1.Canvas);
  Sleep(69);
end;

end.

