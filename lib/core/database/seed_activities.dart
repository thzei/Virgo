/// Role in Architecture: Data Layer / Pre-Seeded Workout Catalog
/// What it does: Stores Virgo's offline catalog of categorized exercises across
/// Gym, Calisthenics, Cardio, Sports, and Yoga & Mobility with MET values.
library;

/// Default exercise rows seeded into SQLite's `activities` table on initialization.
const List<Map<String, dynamic>> defaultSeedActivities =
    <Map<String, dynamic>>[
  // ─── 1. GYM & RESISTANCE (Strength Mode) ───
  {
    'name': 'Barbell Squat',
    'category': 'Gym',
    'met_value': 6.0,
    'target_focus': 'muscle',
    'default_mode': 'strength',
  },
  {
    'name': 'Flat Bench Press',
    'category': 'Gym',
    'met_value': 5.5,
    'target_focus': 'muscle',
    'default_mode': 'strength',
  },
  {
    'name': 'Barbell Deadlift',
    'category': 'Gym',
    'met_value': 6.0,
    'target_focus': 'muscle',
    'default_mode': 'strength',
  },
  {
    'name': 'Overhead Press',
    'category': 'Gym',
    'met_value': 5.0,
    'target_focus': 'muscle',
    'default_mode': 'strength',
  },
  {
    'name': 'Lat Pulldown',
    'category': 'Gym',
    'met_value': 4.8,
    'target_focus': 'muscle',
    'default_mode': 'strength',
  },
  {
    'name': 'Dumbbell Bicep Curls',
    'category': 'Gym',
    'met_value': 4.5,
    'target_focus': 'muscle',
    'default_mode': 'strength',
  },
  {
    'name': 'Tricep Pushdown',
    'category': 'Gym',
    'met_value': 4.5,
    'target_focus': 'muscle',
    'default_mode': 'strength',
  },
  {
    'name': 'Leg Press',
    'category': 'Gym',
    'met_value': 5.5,
    'target_focus': 'muscle',
    'default_mode': 'strength',
  },

  // ─── 2. CALISTHENICS (Strength Mode / Bodyweight) ───
  {
    'name': 'Standard Push-ups',
    'category': 'Calisthenics',
    'met_value': 5.0,
    'target_focus': 'muscle',
    'default_mode': 'strength',
    'is_bodyweight': 1,
  },
  {
    'name': 'Diamond Push-ups',
    'category': 'Calisthenics',
    'met_value': 5.5,
    'target_focus': 'muscle',
    'default_mode': 'strength',
    'is_bodyweight': 1,
  },
  {
    'name': 'Bodyweight Air Squats',
    'category': 'Calisthenics',
    'met_value': 5.0,
    'target_focus': 'balanced',
    'default_mode': 'strength',
    'is_bodyweight': 1,
  },
  {
    'name': 'Walking Lunges',
    'category': 'Calisthenics',
    'met_value': 5.2,
    'target_focus': 'balanced',
    'default_mode': 'strength',
    'is_bodyweight': 1,
  },
  {
    'name': 'Pull-ups',
    'category': 'Calisthenics',
    'met_value': 6.5,
    'target_focus': 'muscle',
    'default_mode': 'strength',
    'is_bodyweight': 1,
  },
  {
    'name': 'Core Plank',
    'category': 'Calisthenics',
    'met_value': 3.8,
    'target_focus': 'balanced',
    'default_mode': 'strength',
    'is_bodyweight': 1,
  },
  {
    'name': 'Dips',
    'category': 'Calisthenics',
    'met_value': 5.8,
    'target_focus': 'muscle',
    'default_mode': 'strength',
    'is_bodyweight': 1,
  },

  // ─── 3. CARDIO (Distance Mode) ───
  {
    'name': 'Outdoor Running',
    'category': 'Cardio',
    'met_value': 8.5,
    'target_focus': 'stamina',
    'default_mode': 'distance',
  },
  {
    'name': 'Treadmill Run',
    'category': 'Cardio',
    'met_value': 8.0,
    'target_focus': 'stamina',
    'default_mode': 'distance',
  },
  {
    'name': 'Outdoor Road Cycling',
    'category': 'Cardio',
    'met_value': 7.5,
    'target_focus': 'stamina',
    'default_mode': 'distance',
  },
  {
    'name': 'Stationary Bike',
    'category': 'Cardio',
    'met_value': 6.8,
    'target_focus': 'stamina',
    'default_mode': 'distance',
  },
  {
    'name': 'Brisk Walking',
    'category': 'Cardio',
    'met_value': 3.8,
    'target_focus': 'balanced',
    'default_mode': 'distance',
  },
  {
    'name': 'Rowing Machine',
    'category': 'Cardio',
    'met_value': 7.0,
    'target_focus': 'stamina',
    'default_mode': 'distance',
  },

  // ─── 4. SPORTS & HIIT (Rounds Mode) ───
  {
    'name': 'Badminton (Match/Casual)',
    'category': 'Sports',
    'met_value': 5.5,
    'target_focus': 'stamina',
    'default_mode': 'rounds',
  },
  {
    'name': 'Jump Rope',
    'category': 'Sports',
    'met_value': 11.8,
    'target_focus': 'stamina',
    'default_mode': 'rounds',
  },
  {
    'name': 'Futsal / Football',
    'category': 'Sports',
    'met_value': 8.0,
    'target_focus': 'stamina',
    'default_mode': 'rounds',
  },
  {
    'name': 'Basketball',
    'category': 'Sports',
    'met_value': 7.5,
    'target_focus': 'stamina',
    'default_mode': 'rounds',
  },
  {
    'name': 'Boxing',
    'category': 'Sports',
    'met_value': 7.8,
    'target_focus': 'stamina',
    'default_mode': 'rounds',
  },
  {
    'name': 'HIIT Circuit',
    'category': 'Sports',
    'met_value': 8.0,
    'target_focus': 'stamina',
    'default_mode': 'rounds',
  },

  // ─── 5. YOGA & MOBILITY ───
  {
    'name': 'Vinyasa Flow Yoga',
    'category': 'Yoga & Mobility',
    'met_value': 4.0,
    'target_focus': 'balanced',
    'default_mode': 'rounds',
    'is_bodyweight': 1,
  },
  {
    'name': 'Hatha Yoga & Stretching',
    'category': 'Yoga & Mobility',
    'met_value': 2.5,
    'target_focus': 'balanced',
    'default_mode': 'rounds',
    'is_bodyweight': 1,
  },
  {
    'name': 'Core Pilates',
    'category': 'Yoga & Mobility',
    'met_value': 3.8,
    'target_focus': 'balanced',
    'default_mode': 'strength',
    'is_bodyweight': 1,
  },
  {
    'name': 'Full-Body Mobility',
    'category': 'Yoga & Mobility',
    'met_value': 3.0,
    'target_focus': 'balanced',
    'default_mode': 'rounds',
    'is_bodyweight': 1,
  },
];
