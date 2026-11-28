"""Independent climate desktop panel; legacy nutrition removed."""
import csv
import json
import math
import os
from pathlib import Path
import sys
import tkinter as tk
from tkinter import filedialog, messagebox, simpledialog, ttk

ROOT = Path(__file__).resolve().parent


def run_climate(air, humidity, leaf):
    from climate_core.climate_monitor import climate_reading
    return climate_reading(air_temp_c=air, rh_percent=humidity, leaf_temp_c=leaf)

def climate_file(path):
    from climate_core.climate_monitor import (
        ALLOWED_OBS, ALLOWED_NUMERICS, MAX_OBSERVATIONS, analyze_climate_timeseries,
    )
    if Path(path).suffix.lower() != '.csv':
        return analyze_climate_timeseries(read_json(path))
    with Path(path).open(encoding='utf-8-sig', newline='') as stream:
        reader = csv.DictReader(stream, strict=True)
        names = reader.fieldnames or []
        required = {'timestamp', 'zone_id', 'sensor_id'}
        if (len(set(names)) != len(names) or not required.issubset(names)
                or set(names) - ALLOWED_OBS or not set(names) & ALLOWED_NUMERICS.keys()):
            raise ValueError('ستون‌های لازم: timestamp, zone_id, sensor_id و حداقل یک ستون اندازه‌گیری مانند air_temp_c و rh_percent')
        observations = []
        for row in reader:
            if None in row or None in row.values():
                raise ValueError(f'تعداد ستون نادرست در خط {reader.line_num}')
            if len(observations) >= MAX_OBSERVATIONS:
                raise ValueError(f'حداکثر تعداد قرائت در هر فایل {MAX_OBSERVATIONS} است.')
            observations.append({key: float(value) if key in ALLOWED_NUMERICS else value.strip()
                                 for key, value in row.items() if value.strip()})
    return analyze_climate_timeseries({'observations': observations})


def read_json(path):
    return json.loads(Path(path).read_text(encoding='utf-8-sig'))


def show(output, value):
    output.configure(state='normal')
    output.delete('1.0', 'end')
    output.insert('1.0', json.dumps(value, ensure_ascii=False, indent=2, allow_nan=False))
    output.configure(state='disabled')
def input_field(parent, label, value='', file=False):
    row = ttk.Frame(parent)
    row.pack(fill='x', pady=3)
    ttk.Label(row, text=label, width=26, anchor='e').pack(side='right')
    variable = tk.StringVar(value=value)
    ttk.Entry(row, textvariable=variable, justify='right').pack(side='right', fill='x', expand=True)
    if file:
        def choose():
            path = filedialog.askopenfilename(parent=parent)
            if path:
                variable.set(path)
        ttk.Button(row, text='انتخاب فایل', command=choose).pack(side='left')
    return variable
def main(mode, destination=None, snapshot=None):
    root = tk.Tk()
    if mode != 'climate':
        raise SystemExit('Nutrition replacement is not installed')
    root.title('AgrinesRO | اقلیم و VPD')
    root.geometry('850x680')
    form = ttk.Frame(root, padding=12)
    form.pack(fill='x')
    output = tk.Text(root, wrap='word', state='disabled')
    scrollbar = ttk.Scrollbar(root, command=output.yview)
    output.configure(yscrollcommand=scrollbar.set)
    scrollbar.pack(side='right', fill='y')
    output.pack(fill='both', expand=True, padx=12, pady=12)

    def calculate(action):
        try:
            result = action()
            if result is not None:
                show(output, result)
        except Exception as error:
            output.configure(state='normal')
            output.delete('1.0', 'end')
            output.configure(state='disabled')
            messagebox.showerror('محاسبه انجام نشد', str(error), parent=root)
    if mode == 'climate':
        air = input_field(form, 'دمای هوا °C')
        humidity = input_field(form, 'رطوبت نسبی ٪')
        leaf = input_field(form, 'دمای برگ °C (اختیاری)')
        ttk.Button(form, text='محاسبه', command=lambda: calculate(
            lambda: run_climate(float(air.get()), float(humidity.get()),
                                float(leaf.get()) if leaf.get().strip() else None))).pack(anchor='e')
        # Independent climate tools.
        def scientific_json(kind):
            formats = [('JSON', '*.json')]
            if kind == 'climate':
                formats.insert(0, ('CSV / JSON', '*.csv *.json'))
            filename = filedialog.askopenfilename(parent=root, filetypes=formats)
            if not filename:
                return
            def execute():
                if kind == 'greenlight':
                    from greenlight_runner import run_external
                    return run_external(filename)
                if kind == 'chronos':
                    from chronos_runner import run_external
                    return run_external(filename)
                if kind == 'climate':
                    return climate_file(filename)
                data = read_json(filename)
                if kind == 'sensor_forecast':
                    from climate_forecast_bridge import forecast_sensor
                    return forecast_sensor(**data)

                raise ValueError('Unknown science panel')
            calculate(execute)
        ttk.Button(form, text='پایش حسگرهای گلخانه و تحلیل نور (CSV / JSON)', command=lambda: scientific_json('climate')).pack(anchor='e')
        ttk.Button(form, text='شبیه‌سازی واقعی GreenLight-Gym2 (JSON)', command=lambda: scientific_json('greenlight')).pack(anchor='e')
        ttk.Button(form, text='پیش‌بینی اقلیم و انرژی Chronos-2 (JSON)', command=lambda: scientific_json('chronos')).pack(anchor='e')
        ttk.Button(form, text='پیش‌بینی هوشمند حسگر کالیبره گلخانه (Chronos-2 / JSON)', command=lambda: scientific_json('sensor_forecast')).pack(anchor='e')

    root.mainloop()

if __name__ == '__main__':
    main(*sys.argv[1:])
