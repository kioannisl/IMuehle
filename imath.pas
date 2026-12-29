unit IMath;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, math;

const
	INaN = (0.0 / 0.0);

function IPower(a, b: double): double;
function IAbs(a: double): double;
function ILogN(a, b: double): double;
function Isech(a: double): double;
function ISqr(a: double): double;
function ITanH(a: double): double;
function ICompFloat(a, b: double; c: double = 0.001): boolean;
function ISignOf(a: double): double;
function IIsWhole(a: double): boolean;

implementation


function IPower(a, b: double): double;
var
	absA: double;
begin
        if (a = 0.0) then begin
		if (b = 0.0) then begin
                        Result := 1.0;
                end else begin
                	Result := 0.0;
                end;
                exit;
        end;
        absA := IAbs(a);
	Result := Power(absA, b);
        if (a < 0.0) then begin
                {if (b < 0.0) then begin
                	if (not IIsWhole(b)) then begin
                		Result := INaN;
                        	exit;
                	end;
                end;}
                if (Odd(Trunc(b))) then begin
                        Result := Result * -1;
                end;
        end;
end;

function IAbs(a: double): double;
begin
       Result := abs(a);
end;

function ILogN(a, b: double): double;
begin
        if (b = 0.0) then begin
                Result := 0.0;
                exit;
        end;
        Result := LogN(a, b);
end;

function Isech(a: double): double;
begin
        Result := 1 / cosh(a);
end;

function ISqr(a: double): double;
begin
        Result := IPower(a, 2);
end;

function ITanH(a: double): double;
begin
        Result := TanH(a);
end;

function ICompFloat(a, b: double; c: double): boolean;
begin
        Result := IAbs(a - b) < c;
end;

function ISignOf(a: double): double;
begin
        if (a < 0.0) then begin
                Result := -1.0;
        end else begin
                Result := 1.0;
        end;
end;

function IIsWhole(a: double): boolean;
begin
        Result := (a mod 1.0) = 0.0;
end;

end.

