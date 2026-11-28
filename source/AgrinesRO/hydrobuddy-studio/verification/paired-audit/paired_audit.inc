procedure AuditCheck(Condition: Boolean; const MessageText: String);
begin
  if not Condition then raise Exception.Create(MessageText);
end;

function ReadMaterial(const FileName, MaterialName: String): String;
var
  Bank: TDbf;
  I: Integer;
begin
  Bank := TDbf.Create(nil);
  try
    Bank.TableName := FileName;
    Bank.Open;
    Bank.Filter := 'Name=' + QuotedStr(MaterialName);
    Bank.Filtered := True;
    Bank.First;
    if Bank.EOF then Exit('');
    Result := Bank.FieldByName('Formula').AsString + '|' +
      Bank.FieldByName('Purity').AsString;
    for I := 0 to 15 do
      Result := Result + '|' + Bank.FieldByName(
        (Form1.FindComponent('Label' + IntToStr(I+1)) as TLabel).Caption).AsString;
  finally
    Bank.Free;
  end;
end;

procedure VerifyAllSubstances;
var
  Names: TStringList;
  I, Index: Integer;
  MaterialName, Expected: String;
begin
  Form1.substances_db := 'selection-substances_win.dbf';
  Form1.substances_used_db := 'selection-substances_used_win.dbf';
  Form1.UpdateList;
  AuditCheck(Form2.ListBox2.Count = 0, 'Expected empty scratch selection');
  Names := TStringList.Create;
  try
    Names.Assign(Form2.ListBox1.Items);
    AuditCheck(Names.Count = 37, 'Unexpected number of active materials');
    Form2.CheckBox1.Checked := True;
    for I := 0 to Names.Count - 1 do
    begin
      MaterialName := Names[I];
      Index := Form2.ListBox1.Items.IndexOf(MaterialName);
      AuditCheck(Index >= 0, 'Missing bank item: ' + MaterialName);
      Form2.ListBox1.Selected[Index] := True;
      Form2.ListBox1SelectionChange(Form2.ListBox1, True);
      AuditCheck(Form2.Button1.Enabled and (Pos(MaterialName, Form2.PopupNotifier1.Title) = 1),
        'Cannot preview bank item: ' + MaterialName);
      WriteLn('CASE material-', I+1, '-left');
      WriteLn('MATERIAL ', MaterialName);

      Expected := ReadMaterial(Form1.substances_db, MaterialName);
      Form2.Button1Click(Form2.Button1);
      Index := Form2.ListBox2.Items.IndexOf(MaterialName);
      AuditCheck((Index >= 0) and (Form2.ListBox1.Items.IndexOf(MaterialName) < 0) and
        (Expected <> '') and (Expected = ReadMaterial(Form1.substances_used_db, MaterialName)),
        'Add/persist mismatch: ' + MaterialName);
      WriteLn('CASE material-', I+1, '-add');
      WriteLn('MATERIAL ', MaterialName, '|', Expected);

      Form2.ListBox2.Selected[Index] := True;
      Form2.ListBox2SelectionChange(Form2.ListBox2, True);
      AuditCheck(Form2.Button2.Enabled and (Pos(MaterialName, Form2.PopupNotifier1.Title) = 1),
        'Cannot preview used item: ' + MaterialName);
      WriteLn('CASE material-', I+1, '-right');
      WriteLn('MATERIAL ', MaterialName);

      Form2.Button2Click(Form2.Button2);
      AuditCheck((Form2.ListBox2.Items.IndexOf(MaterialName) < 0) and
        (Form2.ListBox1.Items.IndexOf(MaterialName) >= 0) and
        (ReadMaterial(Form1.substances_used_db, MaterialName) = ''),
        'Remove/persist mismatch: ' + MaterialName);
      WriteLn('CASE material-', I+1, '-remove');
      WriteLn('MATERIAL ', MaterialName);
      Form1.UpdateList;
    end;
  finally
    Names.Free;
  end;
end;

procedure RunExtendedCalculations;
var
  Group, I: Integer;
  Volume: Double;
begin
  Form1.CheckBox3.Checked := True;
  Form12.ComboBox1.ItemIndex := Form12.ComboBox1.Items.IndexOf('S');
  for Group := 1 to 6 do
    for I := 1 to 7 do
    begin
      Form1.RadioButton1.Checked := True;
      Form1.RadioButton7.Checked := True;
      Form1.RadioButton8.Checked := True;
      Form1.RadioButton10.Checked := True;
      Form1.RadioButton14.Checked := True;
      Form1.RadioButton5.Checked := True;
      Form1.substances_used_db := 'test-fixed.dbf';
      Volume := 25 * I;
      Form1.Edit18.Text := FloatToStr(Volume);
      ClearAndSetTargets(0, 0, 0, 0, 0);
      case Group of
        2: Form6.Edit4.Text := IntToStr(5 * I);
        3: begin
             if Odd(I) then Form1.RadioButton2.Checked := True
             else Form1.RadioButton3.Checked := True;
             Form1.RadioButton9.Checked := True;
           end;
        4: begin
             Form1.RadioButton15.Checked := True;
             case I mod 3 of
               0: Form1.RadioButton11.Checked := True;
               1: Form1.RadioButton12.Checked := True;
               2: Form1.RadioButton13.Checked := True;
             end;
           end;
        5, 6: begin
             Form1.substances_used_db := 'test-targets.dbf';
             Form1.RadioButton4.Checked := True;
             ClearAndSetTargets(204.5+I, 45.4, 248.9+I, 30, 171);
             if Group = 6 then
             begin
               Form1.RadioButton6.Checked := True;
               Form1.Edit17.Text := IntToStr(I+3);
             end;
           end;
      end;
      Form1.Button2Click(Form1.Button2);
      AuditCheck((Form1.StringGrid2.RowCount > 1) and
        (Form1.StringGrid2.Cells[2,1] <> '') and
        (Pos('EC=', Form1.Panel6.Caption) = 1), 'Incomplete calculation snapshot');
      WriteSnapshot('extended-' + IntToStr(Group) + '-' + IntToStr(I));
    end;
end;
