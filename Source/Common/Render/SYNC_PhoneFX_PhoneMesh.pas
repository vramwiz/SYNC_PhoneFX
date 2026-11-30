unit SYNC_PhoneFX_PhoneMesh;

interface

uses Winapi.GDIPOBJ, AviUtl2FilterTypes;

type
  TPhoneMesh = class
  private
    FCasePixels: TArray<TPIXEL_RGBA>;
    FDesign: Integer;
  public
    function Prepare(Design: Integer): Boolean;
    class function Draw(Video: PFILTER_PROC_VIDEO; const CasePixels: TArray<TPIXEL_RGBA>;
      Shake: Single): Boolean; static;
    property CasePixels: TArray<TPIXEL_RGBA> read FCasePixels;
  end;

function NeedsPhoneMesh(Video: PFILTER_PROC_VIDEO): Boolean;
function ReadBitmapPixels(Bitmap: TGPBitmap; var Pixels: TArray<TPIXEL_RGBA>): Boolean;

implementation

uses System.Math, Winapi.GDIPAPI, SYNC_PhoneFX_Graphics;

type
  TPhoneEdge = (peRight, peBottom, peLeft, peTop);
  TPhoneQuad = array[0..3] of TVERTEX_TEXTURE;

const
  CaseDepth = 36;
  HalfWidth = PHONE_WIDTH / 2;
  HalfHeight = PHONE_HEIGHT / 2;
  SideStart = PHONE_WIDTH + 2;
  SideStride = CaseDepth + 2;
  CaseWidth = SideStart + 4 * SideStride;
  CaseHeight = PHONE_HEIGHT;
  CaseResource = 'resource:sync_phonefx_case';
  CornerSteps = 8;

function NeedsPhoneMesh(Video: PFILTER_PROC_VIDEO): Boolean;
var
  Output: TOBJECT_IMAGE_PARAM;
begin
  Result := False;
  if not Assigned(Video^.DrawPoly) or not Assigned(Video^.CreateImageResource) or
    not Assigned(Video^.SetCullingState) or not Assigned(Video^.SetDefaultAnchor) or
    not Assigned(Video^.ExecEffect) or not Assigned(Video^.GetOutputImageParam) then Exit;
  if Video^.Object_^.Flag and (OBJECT_FLAG_GROUP_TARGET or OBJECT_FLAG_CAMERA_TARGET) <> 0 then
    Exit(True);
  if Video^.GetOutputImageParam(nil, 0, @Output, SizeOf(Output)) then
    Result := (Output.RX <> 0) or (Output.RY <> 0);
end;

function ReadBitmapPixels(Bitmap: TGPBitmap; var Pixels: TArray<TPIXEL_RGBA>): Boolean;
var
  Data: TBitmapData;
  Source: PByte;
  Target: PPIXEL_RGBA;
  X, Y, Width, Height: Integer;
begin
  Width := Bitmap.GetWidth;
  Height := Bitmap.GetHeight;
  Result := False;
  if (Width <= 0) or (Height <= 0) then Exit;
  SetLength(Pixels, Width * Height);
  // GDI+ の BGRA を SDK の RGBA に並べ替える。アルファ値は非乗算のまま渡す。
  if Bitmap.LockBits(MakeRect(0, 0, Width, Height), ImageLockModeRead,
    PixelFormat32bppARGB, Data) <> Ok then Exit;
  try
    for Y := 0 to Height - 1 do
    begin
      Source := PByte(NativeInt(Data.Scan0) + NativeInt(Y) * Data.Stride);
      Target := @Pixels[Y * Width];
      for X := 0 to Width - 1 do
      begin
        Target^.R := Source[2];
        Target^.G := Source[1];
        Target^.B := Source[0];
        Target^.A := Source[3];
        Inc(Source, 4);
        Inc(Target);
      end;
    end;
  finally
    Bitmap.UnlockBits(Data);
  end;
  Result := True;
end;

function StripX(Edge: TPhoneEdge): Integer;
begin
  Result := SideStart + Ord(Edge) * SideStride;
end;

function TPhoneMesh.Prepare(Design: Integer): Boolean;
const
  BackColors: array[0..2] of ARGB = ($FF30363C, $FFC4CCD4, $FF415A7D);
  EdgeColors: array[0..2] of ARGB = ($FF484F57, $FF89949F, $FF596F8F);
var
  Bitmap: TGPBitmap;
  Target: TGPGraphics;
  Brush: TGPSolidBrush;
  Pixels: TArray<TPIXEL_RGBA>;
  Edge: TPhoneEdge;
  X: Integer;
begin
  if (Length(FCasePixels) > 0) and (FDesign = Design) then Exit(True);
  Bitmap := TGPBitmap.Create(CaseWidth, CaseHeight, PixelFormat32bppARGB);
  try
    Target := TGPGraphics.Create(Bitmap);
    try
      Target.Clear(0);
      Target.SetSmoothingMode(SmoothingModeAntiAlias);
      FillRound(Target, 1, 1, PHONE_WIDTH - 2, PHONE_HEIGHT - 2, PHONE_RADIUS, $FF101418);
      FillRound(Target, 3, 3, PHONE_WIDTH - 6, PHONE_HEIGHT - 6, PHONE_RADIUS - 2,
        BackColors[Design]);
      FillRound(Target, 31, 36, 143, 154, 23, HousingColors[Design]);
      FillRound(Target, 43, 48, 62, 62, 31, EdgeColors[Design]);
      FillRound(Target, 47, 52, 54, 54, 27, $FF10161D);
      FillRound(Target, 60, 65, 28, 28, 14, $FF283C52);
      FillRound(Target, 65, 70, 9, 9, 4.5, $FF708FA9);
      FillRound(Target, 43, 116, 62, 62, 31, EdgeColors[Design]);
      FillRound(Target, 47, 120, 54, 54, 27, $FF10161D);
      FillRound(Target, 60, 133, 28, 28, 14, $FF283C52);
      FillRound(Target, 65, 138, 9, 9, 4.5, $FF708FA9);
      FillRound(Target, 125, 66, 23, 23, 11.5, $FFF0E5CC);

      Brush := TGPSolidBrush.Create(EdgeColors[Design]);
      try
        for Edge := Low(TPhoneEdge) to High(TPhoneEdge) do
          Target.FillRectangle(Brush, StripX(Edge), 0, CaseDepth, CaseHeight);
      finally
        Brush.Free;
      end;

      X := StripX(peRight);
      FillRound(Target, X + 11, 176, 14, 81, 7, $FF161C23);
      X := StripX(peLeft);
      FillRound(Target, X + 11, CaseHeight - 187, 14, 50, 7, $FF161C23);
      FillRound(Target, X + 11, CaseHeight - 246, 14, 50, 7, $FF161C23);
      X := StripX(peBottom);
      FillRound(Target, X + 9, HalfHeight - 29, 18, 58, 9, HousingColors[Design]);
      FillRound(Target, X + 11, HalfHeight - 26, 14, 52, 7, $FF101418);
      FillRound(Target, X + 17, HalfHeight - 19, 2, 38, 1, $FF727D88);
    finally
      Target.Free;
    end;
    Result := ReadBitmapPixels(Bitmap, Pixels);
    if Result then
    begin
      FCasePixels := Pixels;
      FDesign := Design;
    end;
  finally
    Bitmap.Free;
  end;
end;

class function TPhoneMesh.Draw(Video: PFILTER_PROC_VIDEO; const CasePixels: TArray<TPIXEL_RGBA>;
  Shake: Single): Boolean;
const
  CornerCenters: array[TPhoneEdge, 0..1] of Single = (
    (HalfWidth - 1 - PHONE_RADIUS, 1 - HalfHeight + PHONE_RADIUS),
    (HalfWidth - 1 - PHONE_RADIUS, HalfHeight - 1 - PHONE_RADIUS),
    (1 - HalfWidth + PHONE_RADIUS, HalfHeight - 1 - PHONE_RADIUS),
    (1 - HalfWidth + PHONE_RADIUS, 1 - HalfHeight + PHONE_RADIUS));
var
  Front: TPhoneQuad;
  CaseQuads: array[0..4 * (CornerSteps + 1)] of TPhoneQuad;
  Ring: array[TPhoneEdge, 0..CornerSteps] of TGPPointF;
  Edge, NextEdge: TPhoneEdge;
  Step, QuadIndex: Integer;
  Angle, ScaleX: Single;

  function Vertex(X, Y, Z, U, V: Single): TVERTEX_TEXTURE;
  begin
    Result.X := X * ScaleX + Shake;
    Result.Y := Y;
    Result.Z := Z;
    Result.U := U;
    Result.V := V;
    Result.Alpha := 1;
  end;

  function StripV(Side: TPhoneEdge; const Point: TGPPointF): Single;
  begin
    case Side of
      peRight: Result := HalfHeight + Point.Y;
      peBottom: Result := HalfHeight - Point.X;
      peLeft: Result := HalfHeight - Point.Y;
    else
      Result := HalfHeight + Point.X;
    end;
  end;

  procedure AddStrip(const A, B: TGPPointF; VA, VB: Single);
  var
    UFront, UBack: Single;
  begin
    UFront := (StripX(Edge) + 0.5) / CaseWidth;
    UBack := (StripX(Edge) + CaseDepth - 0.5) / CaseWidth;
    CaseQuads[QuadIndex][0] := Vertex(B.X, B.Y, 0, UFront, VB / CaseHeight);
    CaseQuads[QuadIndex][1] := Vertex(A.X, A.Y, 0, UFront, VA / CaseHeight);
    CaseQuads[QuadIndex][2] := Vertex(A.X, A.Y, CaseDepth, UBack, VA / CaseHeight);
    CaseQuads[QuadIndex][3] := Vertex(B.X, B.Y, CaseDepth, UBack, VB / CaseHeight);
    Inc(QuadIndex);
  end;

begin
  // 正面の振動と同じ変換を、背面と側面を含む筐体全体にかける。
  ScaleX := 1 - 2 * Abs(Shake) / PHONE_WIDTH;
  Front[0] := Vertex(-HalfWidth, -HalfHeight, 0, 0, 0);
  Front[1] := Vertex(HalfWidth, -HalfHeight, 0, 1, 0);
  Front[2] := Vertex(HalfWidth, HalfHeight, 0, 1, 1);
  Front[3] := Vertex(-HalfWidth, HalfHeight, 0, 0, 1);

  // 背面側からカメラが左上に見えるよう、背面の頂点と UV を対応させる。
  CaseQuads[0][0] := Vertex(HalfWidth, -HalfHeight, CaseDepth, 0, 0);
  CaseQuads[0][1] := Vertex(-HalfWidth, -HalfHeight, CaseDepth, PHONE_WIDTH / CaseWidth, 0);
  CaseQuads[0][2] := Vertex(-HalfWidth, HalfHeight, CaseDepth, PHONE_WIDTH / CaseWidth, 1);
  CaseQuads[0][3] := Vertex(HalfWidth, HalfHeight, CaseDepth, 0, 1);
  for Edge := Low(TPhoneEdge) to High(TPhoneEdge) do
    for Step := 0 to CornerSteps do
    begin
      Angle := (Ord(Edge) - 1 + Step / CornerSteps) * Pi / 2;
      Ring[Edge, Step].X := CornerCenters[Edge, 0] + PHONE_RADIUS * Cos(Angle);
      Ring[Edge, Step].Y := CornerCenters[Edge, 1] + PHONE_RADIUS * Sin(Angle);
    end;
  QuadIndex := 1;
  for Edge := Low(TPhoneEdge) to High(TPhoneEdge) do
  begin
    for Step := 0 to CornerSteps - 1 do
      AddStrip(Ring[Edge, Step], Ring[Edge, Step + 1], 0.5, 0.5);
    NextEdge := TPhoneEdge((Ord(Edge) + 1) mod 4);
    AddStrip(Ring[Edge, CornerSteps], Ring[NextEdge, 0],
      StripV(Edge, Ring[Edge, CornerSteps]), StripV(Edge, Ring[NextEdge, 0]));
  end;

  Video^.CreateImageResource(CaseResource, @CasePixels[0], CaseWidth, CaseHeight);
  Video^.SetCullingState(True);
  Result := Video^.DrawPoly(VERTEX_QUAD_TEXTURE, @CaseQuads[0], Length(CaseQuads) * 4,
    CaseResource);
  if Video^.DrawPoly(VERTEX_QUAD_TEXTURE, @Front[0], Length(Front), nil) then Result := True;
  if Result then Video^.SetDefaultAnchor(PHONE_WIDTH, PHONE_HEIGHT);
end;

end.
