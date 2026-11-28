const
  GuideTitlesEn: array[0..8] of String = (
    'Introduction to Agrinest',
    'Calculation and solution preparation',
    'Selecting substances',
    'Substance properties',
    'Calculation settings',
    'Reading results',
    'Formulations',
    'Getting started',
    'Preparing nutrient solutions'
  );
  GuideBodiesEn: array[0..8] of String = (
    'Agrinest Nutrient Studio calculates fertilizer weights required to reach target nutrient concentrations in hydroponics and agriculture. It supports direct addition and separate A and B stock solutions.' + LineEnding + LineEnding +
    'Enter concentration targets in ppm, mol/L, mmol/L or meq/L. Choose metric or imperial units. Edit substance composition, manage fertilizer databases, select degrees of freedom and estimate errors, EC and total cost. Save and reuse formulations.',
    'In target-concentration mode, enter nutrient targets and calculate the fertilizer masses. In weight-to-concentration mode, specify fertilizer masses and calculate resulting concentrations.' + LineEnding + LineEnding +
    'Direct addition uses the volume of the final reservoir. In A/B stock preparation, the entered volume is the volume of the concentrated stock. The concentration factor describes the stock-to-final concentration ratio; follow the program''s dilution instructions.',
    'On Main Page, select Substance Selection. The left list is the substance database; the right list contains substances used in calculations. Select a substance and add it; remove the substance from the active list to return it to the database.' + LineEnding + LineEnding +
    'You can add, edit, or remove custom substances. To edit a substance already selected for calculation, first move it back to the database list, edit it, and select it again. Set Weight is available in the concentration-from-weights mode.',
    'Give each substance a name and descriptive formula. The chemical formula is for reference; the elemental percentage analysis is what the calculator uses. Enter the elemental percentages and specify whether P and K are expressed as elemental P/K or as P2O5/K2O.' + LineEnding + LineEnding +
    'Stock type assigns the substance to A or B; type 0 excludes it from stock preparations. Respect chemical compatibility. Purity describes deviation from ideal composition; for commercial fertilizers with measured elemental percentages, enter these percentages and leave purity at 100%. Cost is per kilogram.',
    'Commercial Fertilizer Reconstruction accepts the percentage analysis and application amount of a commercial fertilizer.' + LineEnding + LineEnding +
    'Water Quality Parameters contribute existing dissolved nutrients to the calculation; measurements can be stored and set as defaults. Instrument Precision defines the error of mass and volume measurements and affects uncertainty estimates.' + LineEnding + LineEnding +
    'Set the final reservoir volume for direct addition or stock reservoir volume for A/B mode. Select liters, gallons, or cubic meters. Output mass may be grams or ounces.',
    'The upper table shows substance names, formulas, weights, and individual preparation costs. The total cost is shown separately. The nutrient results table shows resulting concentrations and source-water contributions.' + LineEnding + LineEnding +
    'Gross Error is the difference between calculated and intended concentrations. Instrumental Error estimates uncertainty introduced by your scale and volume measurements. Predicted EC is displayed under the selected model. In A/B mode the stock preparation instructions include dosage per final liter.',
    'A formulation is a set of target nutrient concentrations. Depending on the selected fertilizers, not all target values can be achieved exactly. Nitrogen is listed separately as nitrate-N and ammonium-N.' + LineEnding + LineEnding +
    'Enter target concentrations, calculate, inspect resulting concentrations, and save the formulation under a name. Stored formulations are available on program launch; selecting one loads its target concentrations. The delete action removes the selected stored formulation.',
    'Open Main Page and select the calculation type, fertilizers, units and volume. Select Carry Out Calculation.' + LineEnding + LineEnding +
    'Read any warning messages before preparing the solution. For example, a large instrumental error on zinc can indicate that a larger preparation volume or a more concentrated stock solution is needed. Save a validated formulation for later use.',
    'For direct addition, initially half-fill the reservoir, add the salts individually, wait for each to dissolve, then top up to the final volume.' + LineEnding + LineEnding +
    'For stocks, use reverse-osmosis water when practical. Dissolve salts in about 80% of the desired stock volume, then top up after dissolution; warming water to 40-50 degrees C may help certain salts dissolve. Measure the final volume after the salts dissolve. Do not mix concentrated A and B stocks together, because calcium and sulfate or phosphate ions may form precipitates. Use the application instructions for final dilution.'
  );
