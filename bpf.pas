unit BPF;

{$mode ObjFPC}{$H+}
{$modeswitch advancedrecords}

interface

uses
	Classes, SysUtils, fgl, imath;

type
        TBPFO = (oNone, oAdd, oMul, oPow, oTanH);

        TBPFID = uint64;
        TBPFIDList = specialize TFPGList<TBPFID>;
	TBPFF = single;
	TBPFSet = class;
	TBPF = packed record
	private
		parent: TBPFSet;
		idx: TBPFID;
	public
                procedure BackProp();
                function Combine(other: array of TBPF): TBPF;
                function Add(b: TBPF): TBPF;
                function Sub(b: TBPF): TBPF;
                function Mul(b: TBPF): TBPF;
                function _Div(b: TBPF): TBPF;
                function Neg: TBPF;
                function Pow(b: TBPF): TBPF;
                function Exp: TBPF;
                function TanH: TBPF;
                function Abs: TBPF;
                function relu: TBPF;
                function copy: TBPF;
                function GetV: TBPFF;
                function GetG: TBPFF;
                class operator <>(const rhs, lhs: TBPF): boolean;
                class operator =(const rhs, lhs: TBPF): boolean;
                class operator +(const rhs, lhs: TBPF): TBPF;
                class operator -(const rhs, lhs: TBPF): TBPF;
                class operator *(const rhs, lhs: TBPF): TBPF;
                class operator /(const rhs, lhs: TBPF): TBPF;
                class operator -(const a: TBPF): TBPF;
	end;

        TBPFList = specialize TFPGList<TBPF>;

	TBPFInfo = packed record
		v: TBPFF;
                g: TBPFF;
                p: array[0..1] of TBPFID;
                id: TBPFID;
                op: TBPFO;
                class operator <>(const rhs, lhs: TBPFInfo): boolean;
                class operator =(const rhs, lhs: TBPFInfo): boolean;
	end;

	TBPFInfoList = specialize TFPGList<TBPFInfo>;

	TBPFSet = class
		bpfs: TBPFInfoList;
                casheBpf: TBPFList;
                guid: TGUID;
                procedure GenCasheBPF;
	public
		constructor Create;
		destructor Destroy; override;
		function CreateRootBPF(pv: TBPFF): TBPF;
                function CreateChildBPF(pv: TBPFF; p1, p2: TBPFID; op : TBPFO): TBPF;
                function GetCashedBPF(idx: uint64): TBPF;
                procedure reset();
    	end;

implementation
const
	BPFInvldID : TBPFID = High(TBPFID);
        MConstE : Double = 2.71828;

        CasheNegOne = 0;
        CasheMCE = 1;
        CasheZero = 2;

procedure TBPFSet.GenCasheBPF;
begin
	self.casheBpf.Clear;
        self.casheBpf.Add(self.CreateRootBPF(-1.0));
        self.casheBpf.Add(self.CreateRootBPF(MConstE));
        self.casheBpf.Add(self.CreateRootBPF(0.0));
end;

constructor TBPFSet.Create;
begin
	self.bpfs := TBPFInfoList.Create;
        assert(CreateGUID(self.guid) = 0);
        self.casheBpf := TBPFList.Create;
        self.GenCasheBPF;
end;

destructor TBPFSet.Destroy;
begin
	FreeAndNil(self.bpfs);
        FreeAndNil(self.casheBpf);
end;

function TBPFSet.CreateRootBPF(pv: TBPFF): TBPF;
var
	info: TBPFInfo;
begin
        info.v := pv;
        info.p[0] := BPFInvldID;
        info.p[1] := BPFInvldID;
        info.g := 0.0;
        info.id := self.bpfs.Count;
        info.op := oNone;
        Result.idx := self.bpfs.Count;
        Result.parent := self;
        self.bpfs.Add(info);
end;

function TBPFSet.CreateChildBPF(pv: TBPFF; p1, p2: TBPFID; op: TBPFO): TBPF;
var
	info: TBPFInfo;
begin
	info.v := pv;
        info.p[0] := p1;
        info.p[1] := p2;
        info.g := 0.0;
        info.id := self.bpfs.Count;
        info.op := op;
        Result.idx := self.bpfs.Count;
        Result.parent := self;
        self.bpfs.Add(info);
end;

function TBPFSet.GetCashedBPF(idx: uint64): TBPF;
begin
	Result := self.casheBPF[idx];
end;

procedure TBPFSet.reset();
begin
	self.bpfs.Clear;
        assert(CreateGUID(self.guid) = 0);
        self.GenCasheBPF;
end;

procedure TBPF.BackProp();
	procedure BuildTopo(bpf: TBPF; var ids: TBPFIDList);
        var
                i: sizeint;
                pBpf: TBPF;
	begin
                if (ids.IndexOf(bpf.idx) = -1) then begin
                	for i := 0 to High(bpf.parent.bpfs[bpf.idx].p) do
                        	if (bpf.parent.bpfs[bpf.idx].p[i] <> BPFInvldID) then begin
                                	pBpf.idx := bpf.parent.bpfs[bpf.idx].p[i];
                        		pBpf.parent := bpf.parent;
                        		BuildTopo(pBpf, ids);
                		end;
                        ids.Add(bpf.idx);
                end;
        end;
var
        ids: TBPFIDList;
        i, j : sizeint;
        tempInfo, info : TBPFInfo;
        list: TBPFInfoList;
begin
	ids := TBPFIDList.Create;
        BuildTopo(Self, ids);
        list := self.parent.bpfs;
        tempInfo := list[self.idx];
       	tempInfo.g := 1.0;
        list[self.idx] := tempInfo;
        for i := ids.count - 1 downto 0 do begin
        	info := Self.parent.bpfs[ids[i]];
                case (info.op) of
                oNone: begin end;
                oAdd: begin
                	for j := 0 to High(info.p) do begin
                                tempInfo := list[info.p[j]];
                                tempInfo.g += info.g;
                                list[info.p[j]] := tempInfo;
                        end;
                end;
                oMul: begin
                	for j := 0 to High(info.p) do begin
                                tempInfo := list[info.p[j]];
                                tempInfo.g += (list[info.p[High(info.p) - j]].v * info.g);
                                list[info.p[j]] := tempInfo;
                        end;
                end;
                oPow: begin
                        tempInfo := list[info.p[0]];
                        tempInfo.g += (list[info.p[1]].v * IPower(list[info.p[0]].v, list[info.p[1]].v - 1) * info.g);
                        list[info.p[0]] := tempInfo;

                        tempInfo := list[info.p[1]];
                        tempInfo.g += (IPower(list[info.p[0]].v, list[info.p[1]].v) * ILogN(MConstE, IAbs(list[info.p[0]].v)) * info.g);
                        list[info.p[1]] := tempInfo;
                end;
                oTanH: begin
                	tempInfo := list[info.p[0]];
                        tempInfo.g += ISqr(ISech(list[info.p[0]].v));
                        list[info.p[0]] := tempInfo;
                end;
                else begin
                   	assert(false);
                end
                end;
        end;
        FreeAndNil(ids);
end;

function TBPF.Combine(other: array of TBPF): TBPF;
var
        i: sizeint;
begin
        assert(Length(other) > 0);
	Result := other[0];
        for i := 1 to High(other) do begin
        	Result := Result.Add(other[i]);
        end;
end;

class operator TBPFInfo.<>(const rhs, lhs: TBPFInfo): boolean;
begin
        Result := rhs.id <> lhs.id;
end;

class operator TBPFInfo.=(const rhs, lhs: TBPFInfo): boolean;
begin
        Result := rhs.id = lhs.id;
end;

function TBPF.Add(b: TBPF): TBPF;
var
        value: TBPFF;
begin
	assert(IsEqualGUID(self.parent.guid, b.parent.guid));
        value := self.parent.bpfs[self.idx].v + self.parent.bpfs[b.idx].v;
        Result := self.parent.CreateChildBPF(value, self.idx, b.idx, oAdd);
end;

function TBPF.Sub(b: TBPF): TBPF;
var
        value: TBPFF;
        temp: TBPF;
begin
	assert(IsEqualGUID(self.parent.guid, b.parent.guid));
        temp := b.Neg();
        value := self.parent.bpfs[self.idx].v + self.parent.bpfs[temp.idx].v;
        Result := self.parent.CreateChildBPF(value, self.idx, temp.idx, oAdd);
end;

function TBPF.Mul(b: TBPF): TBPF;
var
        value: TBPFF;
begin
	assert(IsEqualGUID(self.parent.guid, b.parent.guid));
        value := self.parent.bpfs[self.idx].v * self.parent.bpfs[b.idx].v;
        Result := self.parent.CreateChildBPF(value, self.idx, b.idx, oMul);
end;

function TBPF._Div(b: TBPF): TBPF;
var
        value: TBPFF;
        temp: TBPF;
begin
	assert(IsEqualGUID(self.parent.guid, b.parent.guid));
        temp := b.Pow(self.parent.GetCashedBPF(CasheNegOne));
        value := self.parent.bpfs[self.idx].v * self.parent.bpfs[temp.idx].v;
        Result := self.parent.CreateChildBPF(value, self.idx, temp.idx, oMul);
end;

function TBPF.Neg: TBPF;
begin
        Result := self.Mul(self.parent.GetCashedBPF(CasheNegOne));
end;

function TBPF.Pow(b: TBPF): TBPF;
var
        value: TBPFF;
begin
	assert(IsEqualGUID(self.parent.guid, b.parent.guid));
        value := IPower(self.parent.bpfs[self.idx].v, b.parent.bpfs[b.idx].v);
        Result := self.parent.CreateChildBPF(value, self.idx, b.idx, oPow);
end;

function TBPF.Exp: TBPF;
begin
	Result := self.Pow(self.parent.GetCashedBPF(CasheMCE));
end;

function TBPF.TanH: TBPF;
var
        value: TBPFF;
begin
        value := ITanH(self.parent.bpfs[self.idx].v);
        Result := self.parent.CreateChildBPF(value, self.idx, BPFInvldID, oTanH);
end;

function TBPF.Abs: TBPF;
begin
	if (self.GetV < 0) then begin
                Result := self.Neg;
        end else begin
                Result := self.Copy;
        end;
end;

function TBPF.relu: TBPF;
begin
        if (self.GetV <= 0) then begin
        	Result := self.parent.casheBpf[CasheZero];
        end else begin
                Result := self.copy;
        end;
end;

function TBPF.copy: TBPF;
begin
	Result := self.Add(self.parent.GetCashedBPF(CasheZero));
end;

function TBPF.GetV: TBPFF;
begin
	Result := self.parent.bpfs[self.idx].v;
end;

function TBPF.GetG: TBPFF;
begin
	Result := self.parent.bpfs[self.idx].g;
end;

class operator TBPF.<>(const rhs, lhs: TBPF): boolean;
begin
        Result := not (rhs = lhs);
end;

class operator TBPF.=(const rhs, lhs: TBPF): boolean;
begin
        Result := (IsEqualGUID(rhs.parent.guid, lhs.parent.guid) and (rhs.idx = lhs.idx));
end;

class operator TBPF.+(const rhs, lhs: TBPF): TBPF;
begin
        Result := rhs.Add(lhs);
end;

class operator TBPF.-(const rhs, lhs: TBPF): TBPF;
begin
        Result := rhs.Sub(lhs);
end;

class operator TBPF.*(const rhs, lhs: TBPF): TBPF;
begin
  	 Result := rhs.Mul(lhs);
end;

class operator TBPF./(const rhs, lhs: TBPF): TBPF;
begin
        Result := rhs._Div(lhs);
end;

class operator TBPF.-(const a: TBPF): TBPF;
begin
        Result := a.Neg;
end;

end.

