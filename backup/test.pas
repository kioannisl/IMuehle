unit Test;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, bpf, nn, imath;

procedure testAll;

implementation

function testBPF1: int64;
var
       	root: TBPFSet;
        a, b, c, d, e, f, g, h, i: TBPF;
        dbg : TBPFF;
begin
        try begin
                Result := 0;
	        root := TBPFSet.Create;

                //Add1
                a := root.CreateRootBPF(1);
                b := a + root.CreateRootBPF(2);
                b.BackProp();
                assert(b.GetV = 3.0);
                assert(a.GetG = 1.0);
                root.reset;

                //Add2
                a := root.CreateRootBPF(8.0);
                b := a + a;
                b.BackProp();
                assert(b.GetV = 16.0);
                assert(a.GetG = 2.0);
                root.reset;

                //Sub1
                a := root.CreateRootBPF(1.0);
                b := a - root.CreateRootBPF(2);
                b.BackProp;
                assert(b.GetV = -1);
                assert(a.GetG = 1);
                root.reset;

                //Sub2
               	a := root.CreateRootBPF(1.0);
                b := a - a;
                b.BackProp;
                assert(a.GetG = 0.0);
                assert(b.GetV = 0.0);
                root.reset;

                //Mul1
                a := root.CreateRootBPF(1.0);
                b := a * root.CreateRootBPF(2);
                b.BackProp;
                assert(a.GetG = 2.0);
                assert(b.GetV = 2.0);
                root.reset;

                //Mul2
                a := root.CreateRootBPF(8.0);
                b := a * a;
                b.BackProp;
                assert(a.GetG = 16);
                assert(b.GetV = 64);
                root.reset;

                //Div1
                a := root.CreateRootBPF(8);
                b := a / root.CreateRootBPF(-2);
                b.BackProp;
                dbg := a.GetG;
                assert(a.GetG = -0.5);
                assert(b.GetV = -4);
                root.reset;

                //Div2
                a := root.CreateRootBPF(8);
                b := a / a;
                b.BackProp;
                assert(a.GetG = 0);
                assert(b.GetV = 1);
                root.reset;

                //Pow1
                a := root.CreateRootBPF(8);
                b := a.Pow(root.CreateRootBPF(2));
                b.BackProp;
                assert(a.GetG = 16);
                assert(b.GetV = 64);
                root.reset;

                //Pow2
                a := root.CreateRootBPF(3);
                b := a.Pow(a);
                b.BackProp;
                assert(ICompFloat(a.GetG, 56.6625));
                assert(b.GetV = 27);
                root.reset;

                //relu1
                a := root.CreateRootBPF(8.0);
                b := a.relu;
                b.BackProp;
                assert(a.GetG = 1);
                assert(b.GetV = 8);
                root.reset;

                //relu2
                a := root.CreateRootBPF(-3.0);
                b := a.relu;
                b.BackProp;
                assert(a.GetG = 0);
                assert(b.GetV = 0);
                root.reset;

                //TanH1
                a := root.CreaterootBPF(100);
                b := a.TanH;
                b.BackProp;
                assert(a.GetG = 0.0);
                assert(b.GetV = 1.0);
                root.reset;

                //TanH2
                a := root.CreaterootBPF(1);
                b := a.TanH;
                b.BackProp;
                assert(ICompFloat(a.GetG, 0.41997434161402614));
                assert(ICompFloat(b.GetV, 0.7615941559557649));
                root.reset;

                //super test
                a := root.CreateRootBPF(-4);
                b := a * root.CreateRootBPF(5) - root.CreateRootBPF(23) / root.CreateRootBPF(5);
                c := ((-b) * a) / ((-b) - root.CreateRootBPF(791));
                d := b * c.relu / a;
                e := a * b * c * d;
                f := d / e;
                g := a * c - c * f / b;
                h := e * g - c;
                i := h * b / (f * (a * root.CreateRootBPF(-1)) + e.Pow(f));
		i := i + root.CreateRootBPF(1);
                i.BackProp;
                assert(ICompFloat(i.GetV, 86.13480377197266));
                dbg := a.GetG;
                assert(ICompFloat(a.getG, -203.345703125));
                assert(ICompFloat(b.GetG, -22.36258316040039));
                assert(ICompFloat(c.GetG, 2108.23974609375));
                assert(ICompFloat(d.GetG, 98.42813110351562));
                assert(ICompFloat(e.getG, 10.808828353881836));
                assert(ICompFloat(f.GetG, -380.3653259277344));
                assert(ICompFloat(g.GetG, -161.84487915039062));
                assert(ICompFloat(h.GetG, -16.22368621826172));
                assert(i.GetG = 1.0);
        end
        finally begin
        	FreeAndNil(root);
        end
        end;
end;

function testNN1: uint64;
var
        nn: TNN;
begin
        Result := 0;
	nn := TNN.Create([32, 64, 32]);
    	FreeAndNil(nn);
end;

function testIMath: uint64;
begin
 	Result := 0;

end;

procedure testAll;
var
	testRes: int64;
begin
        testRes := testIMath;
	WriteLn('Test IMath: ', testres);
        if (testRes <> 0) then begin
        	Halt();
        end;

        testRes := testBPF1;
	WriteLn('Test BPF1: ', testres);
        if (testRes <> 0) then begin
        	Halt();
        end;

        testRes := testNN1;
	WriteLn('Test NN1: ', testres);
        if (testRes <> 0) then begin
        	Halt();
        end;
end;

end.

