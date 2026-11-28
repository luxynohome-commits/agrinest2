procedure WriteSnapshot(const CaseName: String);
var
  I: Integer;
begin
  WriteLn('CASE ', CaseName);
  for I := 1 to Form1.StringGrid2.RowCount - 1 do
    with Form1.StringGrid2 do
      WriteLn('SALT ', Cells[0,I], '|', Cells[1,I], '|', Cells[2,I], '|',
        Cells[3,I], '|', Cells[4,I]);
  for I := 1 to Form1.StringGrid1.RowCount - 1 do
    with Form1.StringGrid1 do
      WriteLn('NUTRIENT ', Cells[0,I], '|', Cells[1,I], '|', Cells[2,I],
        '|', Cells[3,I], '|', Cells[4,I]);
  WriteLn('EC ', Form1.Panel6.Caption);
end;

procedure ClearAndSetTargets(N, P, K, Mg, Ca: Double);
var
  I: Integer;
begin
  for I := 1 to 16 do
  begin
    (Form1.FindComponent('Edit' + IntToStr(I)) as TEdit).Text := '0';
    (Form6.FindComponent('Edit' + IntToStr(I)) as TEdit).Text := '0';
  end;
  Form1.Edit1.Text := FloatToStr(N);
  Form1.Edit3.Text := FloatToStr(P);
  Form1.Edit4.Text := FloatToStr(K);
  Form1.Edit5.Text := FloatToStr(Mg);
  Form1.Edit6.Text := FloatToStr(Ca);
end;

procedure RunCalculationRegression;
var
  I: Integer;
begin
  Form1.CheckBox3.Checked := True;
  Form1.Edit18.Text := '100';
  Form1.Edit17.Text := '100';
  Form1.RadioButton1.Checked := True;
  Form1.RadioButton7.Checked := True;
  Form1.RadioButton8.Checked := True;
  Form1.RadioButton10.Checked := True;
  Form1.RadioButton14.Checked := True;
  Form12.ComboBox1.ItemIndex := Form12.ComboBox1.Items.IndexOf('S');
  Form1.substances_used_db := 'test-fixed.dbf';
  ClearAndSetTargets(0, 0, 0, 0, 0);
  Form1.RadioButton5.Checked := True;
  Form1.Button2.Click;
  WriteSnapshot('fixed-mass-100L');

  Form1.Edit18.Text := '200';
  Form6.Edit4.Text := '30';
  Form1.Button2.Click;
  WriteSnapshot('fixed-mass-200L-plus-water');
  Form1.RadioButton15.Checked := True;
  Form1.Button2.Click;
  WriteSnapshot('fixed-mass-200L-empirical-EC');

  Form1.substances_used_db := 'test-targets.dbf';

  Form1.RadioButton14.Checked := True;
  Form1.RadioButton4.Checked := True;
  Form1.Edit18.Text := '100';
  for I := 0 to 1 do
  begin
    if I = 0 then
      ClearAndSetTargets(204.5, 45.4, 248.9, 30, 171)
    else
      ClearAndSetTargets(337, 68.1, 392.5, 60, 342);
    Form1.Button2.Click;
    WriteSnapshot('target-direct-' + IntToStr(I+1));
  end;

  ClearAndSetTargets(204.5, 45.4, 248.9, 30, 171);
  Form1.RadioButton6.Checked := True;
  Form1.Edit17.Text := '10';
  Form1.Button2.Click;
  WriteSnapshot('target-stock-A-B-10x');
  Form1.substances_used_db := 'test-stock-fixed.dbf';
  Form1.CheckBox3.Checked := False;
  Form1.Button2.Click;
  WriteSnapshot('stock-fixed-notifications-on');
  Form1.CheckBox3.Checked := True;
  ClearAndSetTargets(204.5, 45.4, 248.9, 30, 171);
  Form1.Button2.Click;
  WriteSnapshot('stock-fixed-notifications-off');

  Form1.Edit17.Text := '12.5';
  Form1.Button2.Click;
  WriteSnapshot('stock-fixed-12.5x-notifications-off');
  Form1.CheckBox3.Checked := False;
  Form1.Button2.Click;
  WriteSnapshot('stock-fixed-12.5x-notifications-on');
  Form1.CheckBox3.Checked := True;

  Form1.substances_used_db := 'test-bank.dbf';
  Form1.RadioButton7.Checked := True;
  Form1.Edit18.Text := '100';
  for I := 0 to 1 do
  begin
    if I = 0 then
    begin
      ClearAndSetTargets(190, 40, 340, 50, 170);
      Form1.Edit2.Text := '18';
      Form1.Edit7.Text := '360';
      Form1.Edit8.Text := '5';
      Form1.Edit9.Text := '0.55';
      Form1.Edit10.Text := '0.33';
      Form1.Edit11.Text := '0.33';
      Form1.Edit12.Text := '0.05';
      Form1.Edit14.Text := '0.05';
    end
    else
    begin
      ClearAndSetTargets(140, 50, 352, 50, 180);
      Form1.Edit7.Text := '168';
      Form1.Edit8.Text := '5';
      Form1.Edit9.Text := '0.8';
      Form1.Edit10.Text := '0.1';
      Form1.Edit11.Text := '0.3';
      Form1.Edit12.Text := '0.07';
      Form1.Edit14.Text := '0.03';
    end;
    Form1.Button2.Click;
    WriteSnapshot('reference-bank-' + IntToStr(I+1));
  end;
end;
