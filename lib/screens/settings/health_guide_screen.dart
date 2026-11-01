import 'package:flutter/material.dart';

/// Comprehensive Health & Calculation Guide inspired by Samsung Health and Mi Fitness.
/// Explains BMR, TDEE, MOH Asian BMI cutoffs, Suku Suku Separuh plate architecture,
/// and dynamic MET workout burn formulas.
class HealthGuideScreen extends StatelessWidget {
  const HealthGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Health & Calculation Guide'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        children: [
          // Banner
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colorScheme.primaryContainer,
                  colorScheme.surfaceContainerHighest,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colorScheme.primary,
                  child: const Icon(Icons.menu_book, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Science-Backed Fitness Engine',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Learn how Virgo personalizes your calorie targets, body metrics, and workout burns.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 1. BMR & TDEE
          _GuideCard(
            initiallyExpanded: true,
            icon: Icons.local_fire_department_outlined,
            iconColor: Colors.orange,
            title: '1. How BMR & TDEE Work',
            subtitle: 'Resting burn, baseline expenditure & target calories',
            children: [
              const _GuideParagraph(
                heading: 'Basal Metabolic Rate (BMR):',
                body:
                    'Your BMR represents the resting calories your body consumes daily just to maintain basic physiological functions (breathing, heart pump, brain activity, and cell regeneration).',
              ),
              const SizedBox(height: 8),
              const _GuideParagraph(
                heading: 'Regional Calibration (Henry Oxford):',
                body:
                    'Unlike generic international apps that use Western formulas, Virgo implements the Henry Oxford Equation specifically calibrated for Asian and Southeast Asian body composition for maximum metabolic precision.',
              ),
              const SizedBox(height: 8),
              const _GuideParagraph(
                heading: 'Athlete Mode (Katch-McArdle):',
                body:
                    'Athletes with known body fat percentage utilize the Katch-McArdle equation, calculating resting expenditure directly from Lean Body Mass (LBM) to ensure calorie targets reflect higher muscularity.',
              ),
              const SizedBox(height: 8),
              const _GuideParagraph(
                heading: 'Total Daily Energy Expenditure (TDEE):',
                body:
                    'TDEE = BMR × Physical Activity Level (PAL multiplier). It accounts for your lifestyle:\n'
                    '• Sedentary (desk work): 1.20\n'
                    '• Lightly Active (1-3 days exercise): 1.375\n'
                    '• Moderately Active (3-5 days workout): 1.55\n'
                    '• Very Active (6-7 days intense training): 1.725',
              ),
              const SizedBox(height: 8),
              const _GuideParagraph(
                heading: 'Daily Target Calibration:',
                body:
                    '• Weight Loss / Stamina: TDEE - 400 kcal (sustainable deficit)\n'
                    '• Weight Gain / Muscle: TDEE + 400 kcal (clean hypertrophy surplus)\n'
                    '• Maintenance: Baseline TDEE',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 2. BMI Ranges
          _GuideCard(
            icon: Icons.monitor_weight_outlined,
            iconColor: Colors.teal,
            title: '2. Healthy BMI Ranges (Asian MOH)',
            subtitle: 'Ministry of Health clinical thresholds for Asian adults',
            children: [
              const _GuideParagraph(
                heading: 'Why Asian BMI Thresholds Differ:',
                body:
                    'Clinical studies from the World Health Organization (WHO) and Malaysian Ministry of Health (MOH) confirm that Asian populations generally have a higher percentage of visceral body fat and elevated risk of diabetes and cardiovascular complications at lower BMI values than Caucasians.',
              ),
              const SizedBox(height: 12),
              _BmiRow(
                category: 'Underweight',
                range: '< 18.5',
                color: Colors.blue,
                description: 'Increased nutritional risk; focus on caloric density.',
              ),
              const SizedBox(height: 6),
              _BmiRow(
                category: 'Normal / Healthy',
                range: '18.5 – 22.9',
                color: Colors.green,
                description: 'Optimal weight for lowest cardiometabolic risk.',
              ),
              const SizedBox(height: 6),
              _BmiRow(
                category: 'Overweight',
                range: '23.0 – 27.4',
                color: Colors.orange,
                description: 'Moderate risk threshold; activity & portion adjustments advised.',
              ),
              const SizedBox(height: 6),
              _BmiRow(
                category: 'Obese',
                range: '>= 27.5',
                color: Colors.red,
                description: 'High risk threshold; prioritized medical and dietary focus.',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3. Balanced Plate & Macro Splits
          _GuideCard(
            icon: Icons.pie_chart_outline,
            iconColor: Colors.amber.shade800,
            title: '3. Balanced Plate & Macro Splits',
            subtitle: 'Suku Suku Separuh and goal-specific macronutrients',
            children: [
              const _GuideParagraph(
                heading: 'Suku Suku Separuh (Quarter-Quarter-Half):',
                body:
                    'Endorsed by the Malaysian MOH and global dietary guidelines, this visual architecture keeps meals balanced without obsessive calorie weighing:\n'
                    '• 1/4 Plate (Suku) Protein: Fish, chicken breast, eggs, tofu, tempeh, or beans.\n'
                    '• 1/4 Plate (Suku) Complex Carbohydrates: Brown rice, white rice, wholemeal noodles, oats.\n'
                    '• 1/2 Plate (Separuh) Vegetables & Fruit: Leafy greens, ulam, kangkung, papaya, guava.',
              ),
              const SizedBox(height: 10),
              const _GuideParagraph(
                heading: 'Macro Splits by Goal:',
                body:
                    '• Balanced Plate (Maintenance): 50% Carbs, 25% Protein, 25% Fat\n'
                    '• Deficit (Weight Loss / Stamina): 40% Carbs, 35% Protein, 25% Fat (high protein preserves lean tissue)\n'
                    '• Surplus (Muscle Hypertrophy): 45% Carbs, 30% Protein, 25% Fat',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4. Activity Burn & Exercise Calculation
          _GuideCard(
            icon: Icons.fitness_center_outlined,
            iconColor: Colors.indigo,
            title: '4. Activity Burn & Exercise Formulas',
            subtitle: 'METs, speed auto-pace, and strength active/rest time',
            children: [
              const _GuideParagraph(
                heading: 'Real-Time MET Formula:',
                body:
                    'Virgo calculates live energy expenditure using the clinical Metabolic Equivalent of Task (MET) formula:\n'
                    'Burn (kcal/min) = (MET × 3.5 × Weight in kg) / 200',
              ),
              const SizedBox(height: 8),
              const _GuideParagraph(
                heading: 'Mode 1: Distance (Running, Walking, Cycling):',
                body:
                    'Auto-calculates speed (km/h) and pace (min/km). Dynamic MET scaling accounts for speed changes:\n'
                    '• Brisk Walk: 3.5 km/h (2.8 MET) to 6.0 km/h (5.0 MET)\n'
                    '• Running: 7.0 km/h (7.5 MET) to sprint pace >13 km/h (13.5 MET)',
              ),
              const SizedBox(height: 8),
              const _GuideParagraph(
                heading: 'Mode 2: Strength Training (Sets & Reps):',
                body:
                    'Instead of assuming uniform intensity, Virgo splits your workout into:\n'
                    '• Active Lifting Time: sets × reps × 3.5s at high MET (6.0)\n'
                    '• Rest Interval: (sets - 1) × rest seconds at baseline recovery MET (1.5)\n'
                    'This ensures authentic resistance burn rather than inflated aerobic estimates.',
              ),
              const SizedBox(height: 8),
              const _GuideParagraph(
                heading: 'Mode 3: Rounds (Jump Rope & Sports):',
                body:
                    '• Jump Rope: 11.8 MET calibrated to ~110 skips/min cadence.\n'
                    '• Sports (Badminton, Futsal): Casual play (4.5 MET) vs. competitive match play (7.0 MET).',
              ),
              const SizedBox(height: 8),
              const _GuideParagraph(
                heading: 'Body Fat Conversion Reference:',
                body:
                    '1 gram of human body fat stores approximately 7.7 kcal of energy. A 500 kcal daily deficit translates to ~65g of pure fat loss daily (~0.45 kg per week).',
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool initiallyExpanded;

  const _GuideCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.children,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant.withAlpha(80)),
      ),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          leading: CircleAvatar(
            backgroundColor: iconColor.withAlpha(25),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          subtitle: Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: children,
        ),
      ),
    );
  }
}

class _GuideParagraph extends StatelessWidget {
  final String heading;
  final String body;

  const _GuideParagraph({
    required this.heading,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CrossAxisAlignmentColumn(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          body,
          style: theme.textTheme.bodyMedium?.copyWith(
            height: 1.4,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class CrossAxisAlignmentColumn extends StatelessWidget {
  final CrossAxisAlignment crossAxisAlignment;
  final List<Widget> children;

  const CrossAxisAlignmentColumn({
    super.key,
    required this.crossAxisAlignment,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: children,
    );
  }
}

class _BmiRow extends StatelessWidget {
  final String category;
  final String range;
  final Color color;
  final String description;

  const _BmiRow({
    required this.category,
    required this.range,
    required this.color,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              range,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: 13,
                  ),
                ),
                Text(
                  description,
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
