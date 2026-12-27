unit nn;

{$mode ObjFPC}{$H+}

interface

uses
	Classes, SysUtils, bpf, fgl, math;

type
        NSet = TBPFSet;
       	NType = TBPF;
        ListN = specialize TFPGList<NType>;
        ListNN = specialize TFPGList<ListN>;
        ListNNN = specialize TFPGList<ListNN>;
        ListL = specialize TFPGList<uint64>;
        DynListL = array of uint64;
        ListD = specialize TFPGList<double>;
        TBufs = array[0..1] of ListN;
        TSyncPtr = ^uint64;
        TNNWorker = class(TThread)
        private
                amountOfWorkers, rowStart, rowDelta: uint64;
                layers: ListL;
                weights: ListNNN;
                biases: ListNN;
                bufs: TBufs;
                workerSync, finSync: TSyncPtr;
                bpfSet : NSet;
        public
                procedure SetArgs(_amountOfWorkers, _rowStart, _rowDelta: uint64;
                	_layers: ListL; _weights: ListNNN; _biases: ListNN;
                        _bufs: TBufs; _workerSync, _finSync: TSyncPtr; _bpfSet: NSet);
        	procedure Execute; override;
        end;

	TNN = class
        private
                bpfSet: NSet;
        	layers: ListL;
                weights: ListNNN;
                biases: ListNN;
        public
                constructor Create(_layers: ListL);
                constructor Create(_layers: DynListL);
                destructor Destroy; override;
        end;

implementation

procedure TNNWorker.SetArgs(_amountOfWorkers, _rowStart, _rowDelta: uint64;
                	_layers: ListL; _weights: ListNNN; _biases: ListNN;
                        _bufs: TBufs; _workerSync, _finSync: TSyncPtr; _bpfSet: NSet);
begin
	self.amountOfWorkers := _amountOfWorkers;
        self.rowStart := _rowStart;
        self.rowDelta := _rowDelta;
        self.layers := _layers;
        self.weights := _weights;
        self.biases := _biases;
        self.bufs := _bufs;
        self.workerSync := _workerSync;
        self.finSync := _finSync;
        self.bpfSet := _bpfSet;
end;

procedure TNNWorker.Execute;
var
	copySize, i, j, k: sizeint;
        workerSyncTarget: uint64;
        temp: NType;
        currentBufIdx, invrsBufIdx: uint8;
begin
        workerSyncTarget := 0;
        currentBufIdx := 1;
        invrsBufIdx := 0;
        for i := 1 to self.layers.count - 1 do begin
		workerSyncTarget += self.amountOfWorkers;
                for j := self.rowStart to self.rowDelta + self.rowStart - 1 do begin
                        temp := self.biases[i][j].copy;
                	for k := 0 to self.layers[i - 1] do begin
                        	temp += self.weights[i][j][k] * self.bufs[currentBufIdx][k];
                        end;
                        self.bufs[invrsBufIdx][j] := temp;
                        if (currentBufIdx = 1) then begin
                                currentBufIdx := 0;
                                invrsBufIdx := 1;
                        end else begin
                        	currentBufIdx := 1;
                                invrsBufIdx := 0;
                        end;
                        InterLockedIncrement(self.workerSync);
                        while (self.workerSync^ < workerSyncTarget) do begin
				Sleep(1);
                        end;
                end;
        end;
        if (currentBufIdx = 0) then begin
                copySize := min(self.layers.Last - 1, self.rowDelta + self.rowStart - 1);
        	for i := self.rowStart to copySize do begin
                	self.bufs[1][i] := self.bufs[0][i];
                end;
        end;
        InterLockedIncrement(self.finSync);
end;

constructor TNN.Create(_layers: DynListL);
var
        i : sizeint;
        fpgLayers: ListL;
begin
        fpgLayers := ListL.Create;
        for i := 0 to High(_layers) do begin
        	fpgLayers.Add(_layers[i]);
        end;
        self.Create(fpgLayers);
        FreeAndNil(fpgLayers);
end;

constructor TNN.Create(_layers: ListL);
var
        i, j: sizeint;
begin
        self.bpfSet := NSet.Create;
        self.layers := ListL.Create;
        self.layers.Assign(_layers);

        self.biases := ListNN.Create;
        self.biases.Count := self.layers.Count;
        self.biases.Capacity := self.biases.Count;
        self.biases[0] := nil;
        for i := 1 to self.biases.Count - 1 do begin
                self.biases[i] := ListN.Create;
                self.biases[i].Count := self.layers[i];
                self.biases[i].Capacity := self.biases[i].Count;
        end;

        self.weights := ListNNN.Create;
        self.weights.Count := self.layers.Count;
        self.weights.Capacity := self.weights.Count;
        self.weights[0] := nil;
	for i := 1 to self.weights.Count - 1 do begin
                self.weights[i] := ListNN.Create;
                self.weights[i].Count := self.layers[i];
                self.weights[i].Capacity := self.weights[i].Count;
                for j := 0 to self.weights[i].Count - 1 do begin
                	self.weights[i][j] := ListN.Create;
                	self.weights[i][j].Count := self.layers[i - 1];
                	self.weights[i][j].Capacity := self.weights[i][j].Count;
        	end;
        end;
end;

destructor TNN.Destroy;
var
        i, j: sizeint;
begin
        FreeAndNil(self.bpfSet);
        FreeAndNil(self.layers);

        for i := 1 to self.biases.Count - 1 do begin
                self.biases[i].Free; //FreeAndNil würde einen Fehler in diesen Fall produzieren.
        end;
        FreeAndNil(self.biases);

        for i := 1 to self.weights.Count - 1 do begin
                for j := 0 to self.weights[i].count - 1 do begin
                        self.weights[i][j].Free;
                end;
                self.weights[i].Free;
        end;
        FreeAndNil(self.weights);
end;

end.

