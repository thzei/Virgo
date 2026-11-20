import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Comprehensive Health & Calculation Guide inspired by Samsung Health and Mi Fitness.
/// Explains BMR, TDEE, Asian vs Global vs Athlete profiles, BMI cutoffs,
/// Macro Splits, dynamic MET workout formulas, and verified clinical citations.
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
                        'Learn how Virgo personalizes your calorie targets, calculation profiles, and workout burns.',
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
                    'Your BMR represents the resting calories your body consumes daily just to maintain vital physiological processes (breathing, cardiac function, brain metabolism, and cellular repair) without any physical movement.',
              ),
              const SizedBox(height: 8),
              const _GuideParagraph(
                heading: 'Total Daily Energy Expenditure (TDEE):',
                body:
                    'TDEE = BMR × Physical Activity Level (PAL multiplier). It accounts for your overall lifestyle:\n'
                    '• Sedentary (desk job, minimal movement): 1.20\n'
                    '• Lightly Active (1–3 days exercise/week): 1.375\n'
                    '• Moderately Active (3–5 days workout/week): 1.55\n'
                    '• Very Active (6–7 days intense training): 1.725',
              ),
              const SizedBox(height: 8),
              const _GuideParagraph(
                heading: 'Daily Target Calibration:',
                body:
                    '• Weight Loss / Stamina: TDEE - 400 kcal (sustainable fat-loss deficit)\n'
                    '• Weight Gain / Muscle: TDEE + 400 kcal (clean hypertrophy surplus)\n'
                    '• Maintenance: Baseline TDEE',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 2. Calculation Profiles Comparison
          _GuideCard(
            icon: Icons.tune_outlined,
            iconColor: Colors.purple,
            title: '2. Calculation Profiles: Asian vs. Global vs. Athlete',
            subtitle: 'Comparing metabolic equations, BMI cutoffs & use cases',
            children: [
              const _GuideParagraph(
                heading: 'Asian Standard (Regionally Calibrated):',
                body:
                    '• BMR Equation: Henry Oxford (Male 18-29: 15.057*W + 692.2; Male 30-59: 11.472*W + 873.1; Female 18-29: 14.818*W + 486.6; Female 30-59: 8.126*W + 845.6).\n'
                    '• BMI Cutoffs: Asian MOH standard (Healthy 18.5–22.9, Overweight 23.0–27.4, Obese >= 27.5).\n'
                    '• Best For: Southeast Asian and Asian adults, accounting for higher body fat percentage at lower BMI.',
              ),
              const SizedBox(height: 10),
              const _GuideParagraph(
                heading: 'Global (WHO International Standard):',
                body:
                    '• BMR Equation: Mifflin-St Jeor (10*W + 6.25*H - 5*Age + s, where s = +5 for male, -161 for female).\n'
                    '• BMI Cutoffs: International WHO standard (Healthy 18.5–24.9, Overweight 25.0–29.9, Obese >= 30.0).\n'
                    '• Best For: International users seeking standard global epidemiological calibrations.',
              ),
              const SizedBox(height: 10),
              const _GuideParagraph(
                heading: 'Athlete (Lean Body Mass):',
                body:
                    '• BMR Equation: Katch-McArdle (BMR = 370 + 21.6 × LBM, where LBM = Weight × (1 - Body Fat %)).\n'
                    '• Body Fat Input: Requires user body fat % (3%–60%).\n'
                    '• Best For: Resistance trainees, athletes, and muscular individuals where scale weight would otherwise overestimate body fat or underestimate metabolic demand.',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3. BMI Ranges
          _GuideCard(
            icon: Icons.monitor_weight_outlined,
            iconColor: Colors.teal,
            title: '3. Healthy BMI Ranges (Asian MOH vs. WHO)',
            subtitle: 'Why Asian clinical thresholds differ from international cutoffs',
            children: [
              const _GuideParagraph(
                heading: 'Why Asian BMI Thresholds Differ:',
                body:
                    'Clinical studies from the World Health Organization (WHO) and Malaysian Ministry of Health (MOH) confirm that Asian populations generally have a higher percentage of visceral body fat and elevated risk of type-2 diabetes and cardiovascular disease at lower BMI values than Caucasian populations.',
              ),
              const SizedBox(height: 12),
              const _BmiThresholdCard(
                category: 'Underweight',
                asianRange: '< 18.5',
                globalRange: '< 18.5',
                color: Colors.blue,
                description:
                    'Increased nutritional risk; focus on caloric density and nutrient-rich whole foods.',
              ),
              const SizedBox(height: 8),
              const _BmiThresholdCard(
                category: 'Normal / Healthy',
                asianRange: '18.5 – 22.9',
                globalRange: '18.5 – 24.9',
                color: Colors.green,
                description:
                    'Optimal weight threshold for lowest cardiometabolic and chronic disease risk.',
              ),
              const SizedBox(height: 8),
              const _BmiThresholdCard(
                category: 'Overweight',
                asianRange: '23.0 – 27.4',
                globalRange: '25.0 – 29.9',
                color: Colors.orange,
                description:
                    'Moderate risk threshold; activity & portion adjustments advised.',
              ),
              const SizedBox(height: 8),
              const _BmiThresholdCard(
                category: 'Obese',
                asianRange: '≥ 27.5',
                globalRange: '≥ 30.0',
                color: Colors.red,
                description:
                    'High risk threshold; prioritized medical and dietary focus advised.',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4. Macro Splits
          _GuideCard(
            icon: Icons.pie_chart_outline,
            iconColor: Colors.amber.shade800,
            title: '4. Macro Splits & Balanced Nutrition',
            subtitle: 'Goal-specific macronutrient distributions',
            children: [
              const _GuideParagraph(
                heading: 'Balanced Split (Maintenance):',
                body:
                    '50% Carbohydrates / 25% Protein / 25% Fat. Designed for daily metabolic stability, sustained energy, and whole-body vitality.',
              ),
              const SizedBox(height: 10),
              const _GuideParagraph(
                heading: 'High Protein (Muscle Focus):',
                body:
                    '40% Carbohydrates / 35% Protein / 25% Fat. Maximizes muscle protein synthesis and supports progressive overload recovery.',
              ),
              const SizedBox(height: 10),
              const _GuideParagraph(
                heading: 'Endurance Split (Stamina Focus):',
                body:
                    '55% Carbohydrates / 20% Protein / 25% Fat. Prioritizes glycogen replenishment and sustained aerobic endurance output.',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 5. Activity Burn & Exercise Calculation
          _GuideCard(
            icon: Icons.fitness_center_outlined,
            iconColor: Colors.indigo,
            title: '5. Activity Burn & Exercise Formulas',
            subtitle: 'METs, speed auto-pace, and resistance active/rest time',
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
          const SizedBox(height: 12),

          // 6. Scientific References & Sources
          _GuideCard(
            icon: Icons.menu_book,
            iconColor: const Color(0xFF4ADE80),
            title: '6. Scientific References & Sources',
            subtitle: 'Peer-reviewed studies, clinical guidelines & databases',
            children: [
              Text(
                'Tap any reference below to copy its source link to your clipboard:',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              const _ReferenceTile(
                title: '1. WHO Expert Consultation on Asian BMI',
                journal: 'The Lancet (2004)',
                description:
                    'Appropriate body-mass index for Asian populations and its implications for policy and intervention strategies.',
                url: 'https://pubmed.ncbi.nlm.nih.gov/14726171/',
              ),
              const SizedBox(height: 10),
              const _ReferenceTile(
                title: '2. Henry Oxford BMR Equations',
                journal: 'Public Health Nutrition (2005)',
                description:
                    'Basal metabolic rate studies in humans in different climatic and geographic zones, providing calibrated equations for Southeast Asian populations.',
                url: 'https://pubmed.ncbi.nlm.nih.gov/16277825/',
              ),
              const SizedBox(height: 10),
              const _ReferenceTile(
                title: '3. Mifflin-St Jeor Resting Energy Equation',
                journal: 'The American Journal of Clinical Nutrition (1990)',
                description:
                    'A new predictive equation for resting energy expenditure in healthy individuals, established as the global standard BMR equation.',
                url: 'https://pubmed.ncbi.nlm.nih.gov/2305711/',
              ),
              const SizedBox(height: 10),
              const _ReferenceTile(
                title: '4. Compendium of Physical Activities (METs)',
                journal: 'pacompendium.com',
                description:
                    'Comprehensive clinical standardized coding scheme for physical activity energy expenditure and Metabolic Equivalent of Task values.',
                url: 'https://pacompendium.com/',
              ),
              const SizedBox(height: 10),
              const _ReferenceTile(
                title: '5. Malaysian Food Composition Database (MyFCD)',
                journal: 'Ministry of Health Malaysia',
                description:
                    'Official nutritional database of authentic Malaysian foods, macronutrients, and portion sizes.',
                url: 'https://myfcd.moh.gov.my/',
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
    return Column(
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

class _BmiThresholdCard extends StatelessWidget {
  final String category;
  final String asianRange;
  final String globalRange;
  final Color color;
  final String description;

  const _BmiThresholdCard({
    required this.category,
    required this.asianRange,
    required this.globalRange,
    required this.color,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  category,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Asian: $asianRange',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : const Color(0xFF44403C),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Global (WHO): $globalRange',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : const Color(0xFF44403C),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(
              fontSize: 11,
              color:
                  isDark ? const Color(0xFF9CA3AF) : const Color(0xFF78716C),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReferenceTile extends StatelessWidget {
  final String title;
  final String journal;
  final String description;
  final String url;

  const _ReferenceTile({
    required this.title,
    required this.journal,
    required this.description,
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: url));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Copied reference link: $url'),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.40),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.50),
              width: 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          journal,
                          style: TextStyle(
                            fontStyle: FontStyle.italic,
                            fontSize: 11,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.copy,
                    size: 16,
                    color: colorScheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                url,
                style: TextStyle(
                  fontSize: 11,
                  color: colorScheme.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
