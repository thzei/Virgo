/// Role in Architecture: Presentation UI — Health & Calculation Guide Screen
///
/// What it does: Displays scientific documentation for Virgo's BMR/TDEE math,
/// Asian vs. Global BMI cutoffs, macro splits, MET formulas, and citations.
library;

import 'package:flutter/material.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/matte_frosted_app_bar.dart';
import 'widgets/health_guide_cards.dart';

/// Comprehensive Health & Calculation Guide inspired by Samsung Health and Mi Fitness.
///
/// Kept as a dedicated screen linked from Settings so main Dashboard cards stay
/// free of raw scientific formula jargon.
class HealthGuideScreen extends StatelessWidget {
  const HealthGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return MatteScrollHost(
      builder: (context, isScrolled) => Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: MatteFrostedAppBar(
          isScrolled: isScrolled,
          title: const Text('Health & Calculation Guide'),
        ),
        body: AmbientGlassBackground(
          child: Builder(
            builder: (bodyContext) {
              final topInset = MediaQuery.paddingOf(bodyContext).top + 12.0;
              return ListView(
                padding: EdgeInsets.fromLTRB(16, topInset, 16, 24),
                children: [
                  // Top Science Header Banner
                  GlassCard(
                    borderColor: colorScheme.primary,
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: colorScheme.primary,
                          child: const Icon(
                            Icons.menu_book,
                            color: Colors.white,
                            size: 24,
                          ),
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
                                  color: colorScheme.onSurface,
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
          const GuideCard(
            initiallyExpanded: true,
            icon: Icons.local_fire_department_outlined,
            iconColor: Colors.orange,
            title: '1. How BMR & TDEE Work',
            subtitle: 'Resting burn, baseline expenditure & target calories',
            children: [
              GuideParagraph(
                heading: 'Basal Metabolic Rate (BMR):',
                body:
                    'Your BMR represents the resting calories your body consumes daily just to maintain vital physiological processes (breathing, cardiac function, brain metabolism, and cellular repair) without any physical movement.',
              ),
              SizedBox(height: 8),
              GuideParagraph(
                heading: 'Total Daily Energy Expenditure (TDEE):',
                body:
                    'TDEE = BMR × Physical Activity Level (PAL multiplier). It accounts for your overall lifestyle:\n'
                    '• Sedentary (desk job, minimal movement): 1.20\n'
                    '• Lightly Active (1–3 days exercise/week): 1.375\n'
                    '• Moderately Active (3–5 days workout/week): 1.55\n'
                    '• Very Active (6–7 days intense training): 1.725',
              ),
              SizedBox(height: 8),
              GuideParagraph(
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
          const GuideCard(
            icon: Icons.tune_outlined,
            iconColor: Colors.purple,
            title: '2. Calculation Profiles: Asian vs. Global vs. Athlete',
            subtitle: 'Comparing metabolic equations, BMI cutoffs & use cases',
            children: [
              GuideParagraph(
                heading: 'Asian Standard (Regionally Calibrated):',
                body:
                    '• BMR Equation: Henry Oxford (Male 18-29: 15.057*W + 692.2; Male 30-59: 11.472*W + 873.1; Female 18-29: 14.818*W + 486.6; Female 30-59: 8.126*W + 845.6).\n'
                    '• BMI Cutoffs: Asian MOH standard (Healthy 18.5–22.9, Overweight 23.0–27.4, Obese >= 27.5).\n'
                    '• Best For: Southeast Asian and Asian adults, accounting for higher body fat percentage at lower BMI.',
              ),
              SizedBox(height: 10),
              GuideParagraph(
                heading: 'Global (WHO International Standard):',
                body:
                    '• BMR Equation: Mifflin-St Jeor (10*W + 6.25*H - 5*Age + s, where s = +5 for male, -161 for female).\n'
                    '• BMI Cutoffs: International WHO standard (Healthy 18.5–24.9, Overweight 25.0–29.9, Obese >= 30.0).\n'
                    '• Best For: International users seeking standard global epidemiological calibrations.',
              ),
              SizedBox(height: 10),
              GuideParagraph(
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
          const GuideCard(
            icon: Icons.monitor_weight_outlined,
            iconColor: Colors.teal,
            title: '3. Healthy BMI Ranges (Asian MOH vs. WHO)',
            subtitle: 'Why Asian clinical thresholds differ from international cutoffs',
            children: [
              GuideParagraph(
                heading: 'Why Asian BMI Thresholds Differ:',
                body:
                    'Clinical studies from the World Health Organization (WHO) and Malaysian Ministry of Health (MOH) confirm that Asian populations generally have a higher percentage of visceral body fat and elevated risk of type-2 diabetes and cardiovascular disease at lower BMI values than Caucasian populations.',
              ),
              SizedBox(height: 12),
              BmiThresholdCard(
                category: 'Underweight',
                asianRange: '< 18.5',
                globalRange: '< 18.5',
                color: Colors.blue,
                description:
                    'Increased nutritional risk; focus on caloric density and nutrient-rich whole foods.',
              ),
              SizedBox(height: 8),
              BmiThresholdCard(
                category: 'Normal / Healthy',
                asianRange: '18.5 – 22.9',
                globalRange: '18.5 – 24.9',
                color: Colors.green,
                description:
                    'Optimal weight threshold for lowest cardiometabolic and chronic disease risk.',
              ),
              SizedBox(height: 8),
              BmiThresholdCard(
                category: 'Overweight',
                asianRange: '23.0 – 27.4',
                globalRange: '25.0 – 29.9',
                color: Colors.orange,
                description:
                    'Moderate risk threshold; activity & portion adjustments advised.',
              ),
              SizedBox(height: 8),
              BmiThresholdCard(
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
          GuideCard(
            icon: Icons.pie_chart_outline,
            iconColor: Colors.amber.shade800,
            title: '4. Macro Splits & Balanced Nutrition',
            subtitle: 'Goal-specific macronutrient distributions',
            children: const [
              GuideParagraph(
                heading: 'Balanced Split (Maintenance):',
                body:
                    '50% Carbohydrates / 25% Protein / 25% Fat. Designed for daily metabolic stability, sustained energy, and whole-body vitality.',
              ),
              SizedBox(height: 10),
              GuideParagraph(
                heading: 'High Protein (Muscle Focus):',
                body:
                    '40% Carbohydrates / 35% Protein / 25% Fat. Maximizes muscle protein synthesis and supports progressive overload recovery.',
              ),
              SizedBox(height: 10),
              GuideParagraph(
                heading: 'Endurance Split (Stamina Focus):',
                body:
                    '55% Carbohydrates / 20% Protein / 25% Fat. Prioritizes glycogen replenishment and sustained aerobic endurance output.',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 5. Activity Burn & Exercise Calculation
          const GuideCard(
            icon: Icons.fitness_center_outlined,
            iconColor: Colors.indigo,
            title: '5. Activity Burn & Exercise Formulas',
            subtitle: 'METs, speed auto-pace, and resistance active/rest time',
            children: [
              GuideParagraph(
                heading: 'Real-Time MET Formula:',
                body:
                    'Virgo calculates live energy expenditure using the clinical Metabolic Equivalent of Task (MET) formula:\n'
                    'Burn (kcal/min) = (MET × 3.5 × Weight in kg) / 200',
              ),
              SizedBox(height: 8),
              GuideParagraph(
                heading: 'Mode 1: Distance (Running, Walking, Cycling):',
                body:
                    'Auto-calculates speed (km/h) and pace (min/km). Dynamic MET scaling accounts for speed changes:\n'
                    '• Brisk Walk: 3.5 km/h (2.8 MET) to 6.0 km/h (5.0 MET)\n'
                    '• Running: 7.0 km/h (7.5 MET) to sprint pace >13 km/h (13.5 MET)',
              ),
              SizedBox(height: 8),
              GuideParagraph(
                heading: 'Mode 2: Strength Training (Sets & Reps):',
                body:
                    'Instead of assuming uniform intensity, Virgo splits your workout into:\n'
                    '• Active Lifting Time: sets × reps × 3.5s at high MET (6.0)\n'
                    '• Rest Interval: (sets - 1) × rest seconds at baseline recovery MET (1.5)\n'
                    'This ensures authentic resistance burn rather than inflated aerobic estimates.',
              ),
              SizedBox(height: 8),
              GuideParagraph(
                heading: 'Mode 3: Rounds (Jump Rope & Sports):',
                body:
                    '• Jump Rope: 11.8 MET calibrated to ~110 skips/min cadence.\n'
                    '• Sports (Badminton, Futsal): Casual play (4.5 MET) vs. competitive match play (7.0 MET).',
              ),
              SizedBox(height: 8),
              GuideParagraph(
                heading: 'Body Fat Conversion Reference:',
                body:
                    '1 gram of human body fat stores approximately 7.7 kcal of energy. A 500 kcal daily deficit translates to ~65g of pure fat loss daily (~0.45 kg per week).',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 6. Scientific References & Sources
          GuideCard(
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
              const ReferenceTile(
                title: '1. WHO Expert Consultation on Asian BMI',
                journal: 'The Lancet (2004)',
                description:
                    'Appropriate body-mass index for Asian populations and its implications for policy and intervention strategies.',
                url: 'https://pubmed.ncbi.nlm.nih.gov/14726171/',
              ),
              const SizedBox(height: 10),
              const ReferenceTile(
                title: '2. Henry Oxford BMR Equations',
                journal: 'Public Health Nutrition (2005)',
                description:
                    'Basal metabolic rate studies in humans in different climatic and geographic zones, providing calibrated equations for Southeast Asian populations.',
                url: 'https://pubmed.ncbi.nlm.nih.gov/16277825/',
              ),
              const SizedBox(height: 10),
              const ReferenceTile(
                title: '3. Mifflin-St Jeor Resting Energy Equation',
                journal: 'The American Journal of Clinical Nutrition (1990)',
                description:
                    'A new predictive equation for resting energy expenditure in healthy individuals, established as the global standard BMR equation.',
                url: 'https://pubmed.ncbi.nlm.nih.gov/2305711/',
              ),
              const SizedBox(height: 10),
              const ReferenceTile(
                title: '4. Compendium of Physical Activities (METs)',
                journal: 'pacompendium.com',
                description:
                    'Comprehensive clinical standardized coding scheme for physical activity energy expenditure and Metabolic Equivalent of Task values.',
                url: 'https://pacompendium.com/',
              ),
              const SizedBox(height: 10),
              const ReferenceTile(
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
              );
            },
          ),
        ),
      ),
    );
  }
}
