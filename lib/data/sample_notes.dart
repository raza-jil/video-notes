import '../models/convert_request.dart';

/// Demo notes shown after the progress screen (no backend needed).
Map<String, dynamic> buildSampleResult(ConvertRequest r) {
  const base = [
    ['00:00', 'What is photosynthesis?',
        'Plants use sunlight to turn water and carbon dioxide into glucose. Oxygen is released as a by-product.'],
    ['02:15', 'The role of chlorophyll',
        'Chlorophyll is the green pigment in chloroplasts. It absorbs the light needed to power photosynthesis.'],
    ['05:40', 'Light to chemical energy',
        'Light-dependent reactions capture energy. The Calvin cycle uses that energy to build sugars from carbon dioxide.'],
    ['09:20', 'Why photosynthesis matters',
        'Glucose fuels plant growth. Plants form the base of food chains and supply oxygen for other living things.'],
  ];

  final sections = base.map((s) {
    var text = s[2];
    if (r.format == 'Summary') {
      text = text.split('. ').first;
      if (!text.endsWith('.')) text = '$text.';
    }
    return <String, String>{
      'time': r.timestamps ? s[0] : '',
      'title': s[1],
      'text': text,
    };
  }).toList();

  return {
    'title': 'Introduction to Photosynthesis',
    'glance':
        'Plants use sunlight to turn water and carbon dioxide into glucose. This process releases oxygen and supports life on Earth.',
    'duration': '12:48',
    'sections': sections,
  };
}
