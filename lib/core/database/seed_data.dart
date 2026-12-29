class FirstAidTopic {
  final String id;
  final String titleEn;
  final String titleBn;
  final String urgency; // 'Emergency' | 'Urgent' | 'Self-Care'
  final List<String> stepsEn;
  final List<String> stepsBn;
  final String doNotEn;

  const FirstAidTopic({
    required this.id,
    required this.titleEn,
    required this.titleBn,
    required this.urgency,
    required this.stepsEn,
    required this.stepsBn,
    required this.doNotEn,
  });
}

class FoodItem {
  final String nameEn;
  final String nameBn;
  final String category;
  final int caloriesPer100g;
  final double carbsG;
  final double proteinG;
  final double fatG;
  final double fiberG;
  final int sodiumMg;
  final int gi; // Glycemic Index
  final String defaultUnit;
  final double defaultGrams;
  final String keywords;

  const FoodItem({
    required this.nameEn,
    required this.nameBn,
    required this.category,
    required this.caloriesPer100g,
    required this.carbsG,
    required this.proteinG,
    required this.fatG,
    this.fiberG = 1.5,
    this.sodiumMg = 25,
    required this.gi,
    this.defaultUnit = '100g',
    this.defaultGrams = 100,
    this.keywords = '',
  });
}

class SeedData {
  SeedData._();

  static const List<Map<String, dynamic>> labDictionary = [
    {
      'code': 'HB',
      'name_en': 'Hemoglobin (Hb)',
      'name_bn': 'হিমোগ্লোবিন',
      'normal_min': 12.0,
      'normal_max': 17.5,
      'unit': 'g/dL',
      'purpose_bn': 'রক্তে অক্সিজেন বহনকারী প্রোটিনের পরিমাণ ও রক্তস্বল্পতা (Anemia) নির্ণয়।',
      'high_cause_bn': 'পানিশূন্যতা, ধূমপান বা পলি-সাইথেমিয়া।',
      'low_cause_bn': 'আয়রন/ভিটামিন বি-১২ ঘাটতি, রক্তক্ষরণ বা অ্যানিমিয়া।',
    },
    {
      'code': 'FBS',
      'name_en': 'Fasting Blood Sugar',
      'name_bn': 'খালি পেটে রক্তের সুগার',
      'normal_min': 3.9,
      'normal_max': 5.5,
      'unit': 'mmol/L',
      'purpose_bn': '৮-১২ ঘণ্টা না খেয়ে থাকার পর রক্তে গ্লুকোজের মাত্রা পরিমাপ।',
      'high_cause_bn': 'ডায়াবেটিস বা প্রি-ডায়াবেটিস, মানসিক চাপ।',
      'low_cause_bn': 'অতিরিক্ত ইনসুলিন/ওষুধ, দীর্ঘক্ষণ না খেয়ে থাকা।',
    },
    {
      'code': 'HBA1C',
      'name_en': 'HbA1c (3-Month Avg Sugar)',
      'name_bn': 'এইচবিএ১সি (৩ মাসের গড় সুগার)',
      'normal_min': 4.0,
      'normal_max': 5.6,
      'unit': '%',
      'purpose_bn': 'গত ২-৩ মাসের গড় রক্তের শর্করার নিয়ন্ত্রণ অবস্থা বোঝা।',
      'high_cause_bn': 'দীর্ঘমেয়াদী অনিয়ন্ত্রিত ডায়াবেটিস।',
      'low_cause_bn': 'ঘন ঘন লো-সুগার বা হিমোগ্লোবিন সংক্রান্ত সমস্যা।',
    },
    {
      'code': 'CREAT',
      'name_en': 'Serum Creatinine',
      'name_bn': 'সিরাম ক্রিয়েটিনিন',
      'normal_min': 0.6,
      'normal_max': 1.3,
      'unit': 'mg/dL',
      'purpose_bn': 'কিডনির ছাঁকনি ক্ষমতা ও কার্যকারিতা যাচাই।',
      'high_cause_bn': 'কিডনির কার্যকারিতা হ্রাস, পানিশূন্যতা বা ব্যথানাশক ওষুধের প্রভাব।',
      'low_cause_bn': 'পেশির ভর কম থাকা।',
    },
    {
      'code': 'TSH',
      'name_en': 'TSH (Thyroid Stimulating)',
      'name_bn': 'টিএসএইচ (থাইরয়েড)',
      'normal_min': 0.4,
      'normal_max': 4.5,
      'unit': 'mIU/L',
      'purpose_bn': 'থাইরয়েড গ্রন্থির হরমোন ভারসাম্য পরীক্ষা।',
      'high_cause_bn': 'হাইপোথাইরয়েডিজম (থাইরয়েড হরমোন কম তৈরি হওয়া)।',
      'low_cause_bn': 'হাইপারথাইরয়েডিজম (অতিরিক্ত থাইরয়েড হরমোন)।',
    },
    {
      'code': 'CHOL',
      'name_en': 'Total Cholesterol',
      'name_bn': 'টোটাল কোলেস্টেরল',
      'normal_min': 125.0,
      'normal_max': 200.0,
      'unit': 'mg/dL',
      'purpose_bn': 'হৃদরোগ ও রক্তনালীতে চর্বি জমার ঝুঁকি মূল্যায়ন।',
      'high_cause_bn': 'অতিরিক্ত চর্বিযুক্ত খাবার, ব্যায়ামের অভাব, বংশগত কারণ।',
      'low_cause_bn': 'অপুষ্টি বা লিভারের সমস্যা।',
    },
    {
      'code': 'PLT',
      'name_en': 'Platelet Count',
      'name_bn': 'প্লাটিলেট কাউন্ট',
      'normal_min': 150000.0,
      'normal_max': 450000.0,
      'unit': '/µL',
      'purpose_bn': 'রক্ত জমাট বাঁধার ক্ষমতা ও ডেঙ্গু/সংক্রমণ পর্যবেক্ষণ।',
      'high_cause_bn': 'সংক্রমণ, প্রদাহ বা আয়রন ঘাটতি।',
      'low_cause_bn': 'ডেঙ্গু, ভাইরাস জ্বর বা বোন ম্যারো সমস্যা।',
    },
    {
      'code': 'VITD',
      'name_en': 'Vitamin D (25-OH)',
      'name_bn': 'ভিটামিন ডি',
      'normal_min': 30.0,
      'normal_max': 100.0,
      'unit': 'ng/mL',
      'purpose_bn': 'হাড়ের মজবুতি, রোগ প্রতিরোধ ক্ষমতা ও পেশির স্বাস্থ্য যাচাই।',
      'high_cause_bn': 'অতিরিক্ত সাপ্লিমেন্ট গ্রহণ।',
      'low_cause_bn': 'রোদে কম যাওয়া, খাদ্যে ঘাটতি।',
    },
  ];

  static const List<FirstAidTopic> firstAidTopics = [
    FirstAidTopic(
      id: 'burn',
      titleEn: 'Minor Burn & Scalds',
      titleBn: 'পোড়া বা গরম পানিতে ঝলসানো',
      urgency: 'Urgent',
      stepsEn: [
        'Cool the burn under cool (not ice-cold) running water for 15–20 minutes.',
        'Remove rings, watches, or tight clothing gently before swelling starts.',
        'Cover loosely with a clean, non-stick sterile dressing or cling film.',
        'Seek medical care if the burn is larger than your palm, on the face, or blistered deeply.',
      ],
      stepsBn: [
        'পোড়া স্থানে ১৫–২০ মিনিট স্বাভাবিক ঠান্ডা (বরফ নয়) প্রবহমান পানি ঢালুন।',
        'ফুলে যাওয়ার আগেই আংটি, ঘড়ি বা টাইট কাপড় সাবধানে খুলে ফেলুন।',
        'পরিষ্কার জীবাণুমুক্ত গজ বা নন-স্টিক কাপড় দিয়ে আলতোভাবে ঢেকে দিন।',
        'হাতের তালুর চেয়ে বড় বা মুখে/গভীর ফোসকা পড়লে দ্রুত ডাক্তার দেখান।',
      ],
      doNotEn: 'Do NOT apply toothpaste, butter, oil, ice, or break blisters.',
    ),
    FirstAidTopic(
      id: 'choking',
      titleEn: 'Choking (Adult / Child)',
      titleBn: 'গলায় কিছু আটকে শ্বাসরোধ',
      urgency: 'Emergency',
      stepsEn: [
        'Ask "Are you choking?" If the person can cough forcefully, encourage coughing.',
        'If unable to breathe/speak, stand behind and give 5 firm back blows between shoulder blades.',
        'If still blocked, perform 5 abdominal thrusts (Heimlich maneuver) inward & upward above the navel.',
        'Alternate 5 back blows and 5 abdominal thrusts and call emergency services immediately.',
      ],
      stepsBn: [
        'জোরে কাশি দিতে পারলে কাশতে উৎসাহ দিন।',
        'শ্বাস বা কথা বলতে না পারলে পেছনে দাঁড়িয়ে দুই কাঁধের মাঝে ৫ বার দৃঢ়ভাবে চাপড় দিন।',
        'কাজ না হলে নাভির একটু উপরে হাত মুঠো করে ভেতর-উপরের দিকে ৫ বার চাপ দিন (Heimlich)।',
        'জরুরি অ্যাম্বুলেন্স/ডাক্তার ডাকুন।',
      ],
      doNotEn: 'Do NOT blindly put fingers inside the throat or give water while choking.',
    ),
    FirstAidTopic(
      id: 'bleeding',
      titleEn: 'Severe Cut & Bleeding',
      titleBn: 'কেটে যাওয়া ও রক্তপাত',
      urgency: 'Urgent',
      stepsEn: [
        'Apply firm, direct pressure on the wound using a clean cloth or sterile gauze.',
        'If blood soaks through, place another cloth on top — do not remove the first layer.',
        'Elevate the injured limb above heart level if no fracture is suspected.',
        'Seek emergency care if bleeding does not stop after 10 minutes of continuous pressure.',
      ],
      stepsBn: [
        'পরিষ্কার কাপড় বা গজ দিয়ে ক্ষতস্থানে সরাসরি শক্ত করে চাপ দিয়ে ধরুন।',
        'রক্তে ভিজে গেলে প্রথম কাপড় না সরিয়ে উপরে আরেকটি কাপড় দিন।',
        'হাড় না ভাঙলে আহত অঙ্গটি হৃৎপিণ্ডের চেয়ে উঁচুতে তুলে ধরুন।',
        '১০ মিনিটে রক্ত বন্ধ না হলে জরুরি বিভাগে নিন।',
      ],
      doNotEn: 'Do NOT apply turmeric, coffee powder, or dirty cloth on open wounds.',
    ),
    FirstAidTopic(
      id: 'hypoglycemia',
      titleEn: 'Low Blood Sugar (Hypoglycemia)',
      titleBn: 'রক্তের সুগার কমে যাওয়া',
      urgency: 'Emergency',
      stepsEn: [
        'Follow the 15-15 Rule if conscious: give 15g fast-acting carbs (3–4 glucose tablets or 1 tbsp sugar/honey in water).',
        'Wait 15 minutes and re-check blood sugar.',
        'If still below 3.9 mmol/L (70 mg/dL), repeat 15g fast carbs.',
        'If unconscious or unable to swallow, place in recovery position and call emergency immediately.',
      ],
      stepsBn: [
        'জ্ঞান থাকলে ১৫-১৫ নিয়ম মানুন: ১ গ্লাস পানিতে ১ টেবিল চামচ চিনি বা গ্লুকোজ দিন।',
        '১৫ মিনিট পর আবার সুগার মাপুন।',
        '৩.৯ mmol/L-এর নিচে থাকলে আবার ১৫ গ্রাম দ্রুত শর্করা দিন।',
        'অজ্ঞান হয়ে গেলে মুখে কিছু দেবেন না; কাত করে শুইয়ে দ্রুত হাসপাতালে নিন।',
      ],
      doNotEn: 'NEVER pour liquids or food into the mouth of an unconscious person.',
    ),
    FirstAidTopic(
      id: 'snake_bite',
      titleEn: 'Snake Bite Protocol',
      titleBn: 'সাপে কাটা (জরুরি করণীয়)',
      urgency: 'Emergency',
      stepsEn: [
        'Keep the person calm, still, and lying down to slow venom spread.',
        'Immobilize the bitten limb loosely with a splint below heart level.',
        'Remove tight jewelry/watches near the bite before swelling.',
        'Transport immediately to the nearest hospital with antivenom.',
      ],
      stepsBn: [
        'রোগীকে শান্ত রাখুন ও নড়াচড়া সম্পূর্ণ বন্ধ রাখুন।',
        'কামড়ানো অঙ্গটি কাঠ/ব্যান্ডেজ দিয়ে আলতোভাবে স্থির রাখুন।',
        'অবিলম্বে নিকটস্থ সরকারি হাসপাতালে (যেখানে অ্যান্টিভেনম আছে) নিয়ে যান।',
      ],
      doNotEn: 'Do NOT cut the wound, suck venom, apply tight tourniquet, or rely on traditional healers.',
    ),
  ];

  /// 60+ Bangladeshi & Global Base Foods for offline Food List + Auto Calorie Calculator
  static const List<FoodItem> localFoods = [
    // Grains & Staples
    FoodItem(nameEn: 'Steamed White Rice', nameBn: 'সাদা ভাত', category: 'Grains', caloriesPer100g: 130, carbsG: 28.2, proteinG: 2.7, fatG: 0.3, fiberG: 0.4, sodiumMg: 1, gi: 73, defaultUnit: '1 plate (200g)', defaultGrams: 200, keywords: 'rice vat bhat white'),
    FoodItem(nameEn: 'Brown / Red Rice (Lal Chal)', nameBn: 'লাল চালের ভাত', category: 'Grains', caloriesPer100g: 112, carbsG: 23.5, proteinG: 2.6, fatG: 0.9, fiberG: 1.8, sodiumMg: 4, gi: 50, defaultUnit: '1 plate (200g)', defaultGrams: 200, keywords: 'brown red rice lal chal'),
    FoodItem(nameEn: 'Whole Wheat Ruti (Atta)', nameBn: 'লাল আটার রুটি', category: 'Grains', caloriesPer100g: 240, carbsG: 46.0, proteinG: 8.5, fatG: 1.8, fiberG: 4.5, sodiumMg: 180, gi: 52, defaultUnit: '1 piece (40g)', defaultGrams: 40, keywords: 'roti ruti chapati atta wheat'),
    FoodItem(nameEn: 'Plain Paratha', nameBn: 'পরোটা', category: 'Grains', caloriesPer100g: 320, carbsG: 42.0, proteinG: 7.0, fatG: 13.5, fiberG: 2.5, sodiumMg: 290, gi: 62, defaultUnit: '1 piece (70g)', defaultGrams: 70, keywords: 'paratha porota'),
    FoodItem(nameEn: 'Vegetable Khichuri', nameBn: 'সবজি খিচুড়ি', category: 'Grains', caloriesPer100g: 145, carbsG: 24.0, proteinG: 4.5, fatG: 3.4, fiberG: 2.1, sodiumMg: 220, gi: 58, defaultUnit: '1 bowl (220g)', defaultGrams: 220, keywords: 'khichuri khichdi'),
    FoodItem(nameEn: 'Chicken Biryani', nameBn: 'চিকেন বিরিয়ানি', category: 'Grains', caloriesPer100g: 195, carbsG: 24.0, proteinG: 9.2, fatG: 6.8, fiberG: 1.2, sodiumMg: 360, gi: 68, defaultUnit: '1 plate (280g)', defaultGrams: 280, keywords: 'biryani biriyani kacchi'),
    FoodItem(nameEn: 'Rolled Oats (Cooked)', nameBn: 'ওটস (রান্না)', category: 'Grains', caloriesPer100g: 71, carbsG: 12.0, proteinG: 2.5, fatG: 1.5, fiberG: 1.7, sodiumMg: 49, gi: 55, defaultUnit: '1 bowl (200g)', defaultGrams: 200, keywords: 'oats oatmeal'),
    FoodItem(nameEn: 'Puffed Rice (Muri)', nameBn: 'মুড়ি', category: 'Snacks', caloriesPer100g: 380, carbsG: 84.0, proteinG: 6.5, fatG: 0.6, fiberG: 1.5, sodiumMg: 120, gi: 82, defaultUnit: '1 cup (30g)', defaultGrams: 30, keywords: 'muri puffed rice'),
    FoodItem(nameEn: 'Flattened Rice (Chira)', nameBn: 'চিড়া', category: 'Grains', caloriesPer100g: 345, carbsG: 77.0, proteinG: 6.6, fatG: 1.2, fiberG: 2.0, sodiumMg: 15, gi: 65, defaultUnit: '1 cup (60g)', defaultGrams: 60, keywords: 'chira poha flattened rice'),
    FoodItem(nameEn: 'Whole Wheat Bread', nameBn: 'ব্রাউন ব্রেড / পাউরুটি', category: 'Grains', caloriesPer100g: 250, carbsG: 44.0, proteinG: 9.0, fatG: 3.2, fiberG: 5.5, sodiumMg: 410, gi: 54, defaultUnit: '2 slices (60g)', defaultGrams: 60, keywords: 'bread toast pauruti'),
    FoodItem(nameEn: 'Cooked Noodles / Pasta', nameBn: 'নুডলস / পাস্তা', category: 'Grains', caloriesPer100g: 138, carbsG: 25.0, proteinG: 4.5, fatG: 2.1, fiberG: 1.2, sodiumMg: 210, gi: 55, defaultUnit: '1 bowl (180g)', defaultGrams: 180, keywords: 'noodles pasta'),

    // Proteins (Eggs, Meat, Fish, Lentils)
    FoodItem(nameEn: 'Boiled Egg', nameBn: 'সিদ্ধ ডিম', category: 'Protein', caloriesPer100g: 155, carbsG: 1.1, proteinG: 12.6, fatG: 10.6, fiberG: 0.0, sodiumMg: 124, gi: 0, defaultUnit: '1 piece (50g)', defaultGrams: 50, keywords: 'egg dim boiled'),
    FoodItem(nameEn: 'Omelette / Fried Egg', nameBn: 'ডিম ভাজি / অমলেট', category: 'Protein', caloriesPer100g: 196, carbsG: 1.5, proteinG: 13.0, fatG: 15.0, fiberG: 0.0, sodiumMg: 260, gi: 0, defaultUnit: '1 piece (60g)', defaultGrams: 60, keywords: 'omelette fried egg dim bhaji'),
    FoodItem(nameEn: 'Grilled Chicken Breast', nameBn: 'গ্রিলড চিকেন', category: 'Protein', caloriesPer100g: 165, carbsG: 0.0, proteinG: 31.0, fatG: 3.6, fiberG: 0.0, sodiumMg: 74, gi: 0, defaultUnit: '100g', defaultGrams: 100, keywords: 'chicken murgi breast grilled'),
    FoodItem(nameEn: 'Chicken Curry (Deshi)', nameBn: 'মুরগির মাংস (ভুনা/ঝোল)', category: 'Protein', caloriesPer100g: 178, carbsG: 3.5, proteinG: 19.5, fatG: 9.5, fiberG: 0.8, sodiumMg: 340, gi: 0, defaultUnit: '1 bowl (150g)', defaultGrams: 150, keywords: 'chicken curry murgi mangsho'),
    FoodItem(nameEn: 'Beef Curry (Lean)', nameBn: 'গরুর মাংস ভুনা', category: 'Protein', caloriesPer100g: 215, carbsG: 3.0, proteinG: 22.0, fatG: 12.5, fiberG: 0.5, sodiumMg: 380, gi: 0, defaultUnit: '1 bowl (120g)', defaultGrams: 120, keywords: 'beef goru mangsho'),
    FoodItem(nameEn: 'Mutton Curry', nameBn: 'খাসির মাংস', category: 'Protein', caloriesPer100g: 245, carbsG: 2.5, proteinG: 20.0, fatG: 16.5, fiberG: 0.4, sodiumMg: 390, gi: 0, defaultUnit: '1 bowl (120g)', defaultGrams: 120, keywords: 'mutton khashi goat'),
    FoodItem(nameEn: 'Rohu / Rui Fish Curry', nameBn: 'রুই মাছ', category: 'Protein', caloriesPer100g: 145, carbsG: 1.5, proteinG: 18.0, fatG: 7.0, fiberG: 0.3, sodiumMg: 260, gi: 0, defaultUnit: '1 piece (100g)', defaultGrams: 100, keywords: 'fish mach rui rohu'),
    FoodItem(nameEn: 'Hilsha (Ilish) Fish', nameBn: 'ইলিশ মাছ', category: 'Protein', caloriesPer100g: 225, carbsG: 1.0, proteinG: 19.0, fatG: 16.0, fiberG: 0.0, sodiumMg: 240, gi: 0, defaultUnit: '1 piece (100g)', defaultGrams: 100, keywords: 'ilish hilsha fish mach'),
    FoodItem(nameEn: 'Tilapia / Pangas Fish', category: 'Protein', nameBn: 'তেলাপিয়া মাছ', caloriesPer100g: 128, carbsG: 0.0, proteinG: 24.0, fatG: 3.0, fiberG: 0.0, sodiumMg: 60, gi: 0, defaultUnit: '1 piece (100g)', defaultGrams: 100, keywords: 'tilapia fish mach'),
    FoodItem(nameEn: 'Masoor Dal (Cooked)', nameBn: 'মসুর ডাল (রান্না)', category: 'Protein', caloriesPer100g: 116, carbsG: 20.1, proteinG: 9.0, fatG: 0.4, fiberG: 7.9, sodiumMg: 180, gi: 29, defaultUnit: '1 cup (180g)', defaultGrams: 180, keywords: 'dal masoor lentil'),
    FoodItem(nameEn: 'Mug Dal (Cooked)', nameBn: 'মুগ ডাল', category: 'Protein', caloriesPer100g: 105, carbsG: 19.0, proteinG: 7.2, fatG: 0.5, fiberG: 7.6, sodiumMg: 170, gi: 31, defaultUnit: '1 cup (180g)', defaultGrams: 180, keywords: 'mug moong dal'),
    FoodItem(nameEn: 'Boiled Chickpeas (Chola)', nameBn: 'সিদ্ধ ছোলা', category: 'Protein', caloriesPer100g: 164, carbsG: 27.4, proteinG: 8.9, fatG: 2.6, fiberG: 7.6, sodiumMg: 24, gi: 28, defaultUnit: '1 cup (150g)', defaultGrams: 150, keywords: 'chola chickpeas'),
    FoodItem(nameEn: 'Paneer / Cottage Cheese', nameBn: 'পনির', category: 'Protein', caloriesPer100g: 265, carbsG: 3.4, proteinG: 18.3, fatG: 20.8, fiberG: 0.0, sodiumMg: 18, gi: 14, defaultUnit: '50g', defaultGrams: 50, keywords: 'paneer cheese'),

    // Vegetables
    FoodItem(nameEn: 'Spinach / Palong Shak', nameBn: 'পালং শাক', category: 'Vegetables', caloriesPer100g: 23, carbsG: 3.6, proteinG: 2.9, fatG: 0.4, fiberG: 2.2, sodiumMg: 79, gi: 15, defaultUnit: '1 cup (100g)', defaultGrams: 100, keywords: 'spinach palong shak'),
    FoodItem(nameEn: 'Red Amaranth (Lal Shak)', nameBn: 'লাল শাক', category: 'Vegetables', caloriesPer100g: 32, carbsG: 4.5, proteinG: 3.2, fatG: 0.4, fiberG: 2.5, sodiumMg: 60, gi: 15, defaultUnit: '1 cup (100g)', defaultGrams: 100, keywords: 'lal shak amaranth'),
    FoodItem(nameEn: 'Boiled Potato (Alu)', nameBn: 'সিদ্ধ আলু', category: 'Vegetables', caloriesPer100g: 87, carbsG: 20.1, proteinG: 1.9, fatG: 0.1, fiberG: 1.8, sodiumMg: 4, gi: 78, defaultUnit: '1 medium (130g)', defaultGrams: 130, keywords: 'potato alu aloo'),
    FoodItem(nameEn: 'Mixed Vegetable Curry', nameBn: 'মিক্সড সবজি', category: 'Vegetables', caloriesPer100g: 75, carbsG: 9.5, proteinG: 2.2, fatG: 3.1, fiberG: 2.8, sodiumMg: 210, gi: 35, defaultUnit: '1 bowl (150g)', defaultGrams: 150, keywords: 'sabji vegetable curry'),
    FoodItem(nameEn: 'Cucumber (Shosha)', nameBn: 'শসা', category: 'Vegetables', caloriesPer100g: 15, carbsG: 3.6, proteinG: 0.7, fatG: 0.1, fiberG: 0.5, sodiumMg: 2, gi: 15, defaultUnit: '1 medium (100g)', defaultGrams: 100, keywords: 'cucumber shosha salad'),
    FoodItem(nameEn: 'Tomato', nameBn: 'টমেটো', category: 'Vegetables', caloriesPer100g: 18, carbsG: 3.9, proteinG: 0.9, fatG: 0.2, fiberG: 1.2, sodiumMg: 5, gi: 15, defaultUnit: '1 medium (100g)', defaultGrams: 100, keywords: 'tomato'),
    FoodItem(nameEn: 'Bitter Gourd (Korola)', nameBn: 'করলা ভাজি', category: 'Vegetables', caloriesPer100g: 42, carbsG: 5.5, proteinG: 1.4, fatG: 1.6, fiberG: 2.8, sodiumMg: 120, gi: 20, defaultUnit: '100g', defaultGrams: 100, keywords: 'korola bitter gourd karela'),
    FoodItem(nameEn: 'Okra / Bhindi (Dherosh)', nameBn: 'ঢেঁড়স', category: 'Vegetables', caloriesPer100g: 33, carbsG: 7.5, proteinG: 1.9, fatG: 0.2, fiberG: 3.2, sodiumMg: 7, gi: 20, defaultUnit: '100g', defaultGrams: 100, keywords: 'okra bhindi dherosh'),
    FoodItem(nameEn: 'Cauliflower (Fulkopi)', nameBn: 'ফুলকপি', category: 'Vegetables', caloriesPer100g: 25, carbsG: 5.0, proteinG: 1.9, fatG: 0.3, fiberG: 2.0, sodiumMg: 30, gi: 15, defaultUnit: '100g', defaultGrams: 100, keywords: 'cauliflower fulkopi'),
    FoodItem(nameEn: 'Broccoli', nameBn: 'ব্রকলি', category: 'Vegetables', caloriesPer100g: 34, carbsG: 6.6, proteinG: 2.8, fatG: 0.4, fiberG: 2.6, sodiumMg: 33, gi: 15, defaultUnit: '100g', defaultGrams: 100, keywords: 'broccoli'),

    // Fruits
    FoodItem(nameEn: 'Guava (Peyara)', nameBn: 'পেয়ারা', category: 'Fruits', caloriesPer100g: 68, carbsG: 14.3, proteinG: 2.6, fatG: 1.0, fiberG: 5.4, sodiumMg: 2, gi: 12, defaultUnit: '1 medium (120g)', defaultGrams: 120, keywords: 'guava peyara'),
    FoodItem(nameEn: 'Ripe Banana (Kola)', nameBn: 'পাকা কলা', category: 'Fruits', caloriesPer100g: 89, carbsG: 22.8, proteinG: 1.1, fatG: 0.3, fiberG: 2.6, sodiumMg: 1, gi: 51, defaultUnit: '1 medium (110g)', defaultGrams: 110, keywords: 'banana kola'),
    FoodItem(nameEn: 'Apple', nameBn: 'আপেল', category: 'Fruits', caloriesPer100g: 52, carbsG: 13.8, proteinG: 0.3, fatG: 0.2, fiberG: 2.4, sodiumMg: 1, gi: 36, defaultUnit: '1 medium (150g)', defaultGrams: 150, keywords: 'apple apel'),
    FoodItem(nameEn: 'Ripe Papaya (Pepe)', nameBn: 'পাকা পেঁপে', category: 'Fruits', caloriesPer100g: 43, carbsG: 10.8, proteinG: 0.5, fatG: 0.3, fiberG: 1.7, sodiumMg: 8, gi: 60, defaultUnit: '1 bowl (150g)', defaultGrams: 150, keywords: 'papaya pepe'),
    FoodItem(nameEn: 'Orange (Komola)', nameBn: 'কমলা / মাল্টা', category: 'Fruits', caloriesPer100g: 47, carbsG: 11.8, proteinG: 0.9, fatG: 0.1, fiberG: 2.4, sodiumMg: 0, gi: 43, defaultUnit: '1 medium (130g)', defaultGrams: 130, keywords: 'orange komola malta'),
    FoodItem(nameEn: 'Ripe Mango (Aam)', nameBn: 'পাকা আম', category: 'Fruits', caloriesPer100g: 60, carbsG: 15.0, proteinG: 0.8, fatG: 0.4, fiberG: 1.6, sodiumMg: 1, gi: 51, defaultUnit: '1 cup (160g)', defaultGrams: 160, keywords: 'mango aam'),
    FoodItem(nameEn: 'Watermelon (Tormuj)', nameBn: 'তরমুজ', category: 'Fruits', caloriesPer100g: 30, carbsG: 7.6, proteinG: 0.6, fatG: 0.2, fiberG: 0.4, sodiumMg: 1, gi: 72, defaultUnit: '1 bowl (200g)', defaultGrams: 200, keywords: 'watermelon tormuj'),
    FoodItem(nameEn: 'Dates (Khejur)', nameBn: 'খেজুর', category: 'Fruits', caloriesPer100g: 277, carbsG: 75.0, proteinG: 1.8, fatG: 0.2, fiberG: 6.7, sodiumMg: 1, gi: 42, defaultUnit: '3 pieces (24g)', defaultGrams: 24, keywords: 'dates khejur'),

    // Dairy & Drinks
    FoodItem(nameEn: 'Plain Yogurt (Tok Doi)', nameBn: 'টক দই', category: 'Dairy', caloriesPer100g: 61, carbsG: 4.7, proteinG: 3.5, fatG: 3.3, fiberG: 0.0, sodiumMg: 46, gi: 14, defaultUnit: '1 cup (150g)', defaultGrams: 150, keywords: 'yogurt tok doi curd'),
    FoodItem(nameEn: 'Sweet Yogurt (Mishti Doi)', nameBn: 'মিষ্টি দই', category: 'Dairy', caloriesPer100g: 135, carbsG: 20.0, proteinG: 3.8, fatG: 4.2, fiberG: 0.0, sodiumMg: 50, gi: 55, defaultUnit: '1 cup (120g)', defaultGrams: 120, keywords: 'mishti doi sweet yogurt'),
    FoodItem(nameEn: 'Whole Milk (Dudh)', nameBn: 'গরুর দুধ', category: 'Dairy', caloriesPer100g: 61, carbsG: 4.8, proteinG: 3.2, fatG: 3.3, fiberG: 0.0, sodiumMg: 43, gi: 31, defaultUnit: '1 glass (250ml)', defaultGrams: 250, keywords: 'milk dudh'),
    FoodItem(nameEn: 'Milk Tea (With Sugar)', nameBn: 'দুধ চা (চিনিসহ)', category: 'Drinks', caloriesPer100g: 48, carbsG: 7.5, proteinG: 1.2, fatG: 1.5, fiberG: 0.0, sodiumMg: 15, gi: 55, defaultUnit: '1 cup (150ml)', defaultGrams: 150, keywords: 'tea cha milk'),
    FoodItem(nameEn: 'Black / Green Tea (Unsweetened)', nameBn: 'রং চা / গ্রিন টি', category: 'Drinks', caloriesPer100g: 1, carbsG: 0.2, proteinG: 0.0, fatG: 0.0, fiberG: 0.0, sodiumMg: 2, gi: 0, defaultUnit: '1 cup (180ml)', defaultGrams: 180, keywords: 'green black tea rong cha'),
    FoodItem(nameEn: 'Black Coffee', nameBn: 'ব্ল্যাক কফি', category: 'Drinks', caloriesPer100g: 2, carbsG: 0.0, proteinG: 0.1, fatG: 0.0, fiberG: 0.0, sodiumMg: 2, gi: 0, defaultUnit: '1 cup (180ml)', defaultGrams: 180, keywords: 'coffee black'),
    FoodItem(nameEn: 'Green Coconut Water (Dab)', nameBn: 'ডাবের পানি', category: 'Drinks', caloriesPer100g: 19, carbsG: 3.7, proteinG: 0.7, fatG: 0.2, fiberG: 1.1, sodiumMg: 105, gi: 54, defaultUnit: '1 glass (250ml)', defaultGrams: 250, keywords: 'coconut dab pani'),

    // Snacks, Nuts, Oils & Condiments
    FoodItem(nameEn: 'Almonds (Kath Badam)', nameBn: 'কাঠবাদাম', category: 'Snacks', caloriesPer100g: 579, carbsG: 21.6, proteinG: 21.2, fatG: 49.9, fiberG: 12.5, sodiumMg: 1, gi: 0, defaultUnit: '10 pieces (14g)', defaultGrams: 14, keywords: 'almond badam nuts'),
    FoodItem(nameEn: 'Roasted Peanuts (Chana Badam)', nameBn: 'চিনাবাদাম', category: 'Snacks', caloriesPer100g: 567, carbsG: 16.1, proteinG: 25.8, fatG: 49.2, fiberG: 8.5, sodiumMg: 18, gi: 14, defaultUnit: '30g', defaultGrams: 30, keywords: 'peanut china badam'),
    FoodItem(nameEn: 'Singara / Samosa', nameBn: 'সিঙ্গারা / সমুচা', category: 'Snacks', caloriesPer100g: 280, carbsG: 32.0, proteinG: 5.5, fatG: 14.5, fiberG: 2.2, sodiumMg: 380, gi: 68, defaultUnit: '1 piece (60g)', defaultGrams: 60, keywords: 'singara samosa'),
    FoodItem(nameEn: 'Fuchka (6 pcs)', nameBn: 'ফুচকা', category: 'Snacks', caloriesPer100g: 220, carbsG: 34.0, proteinG: 5.0, fatG: 7.0, fiberG: 3.0, sodiumMg: 420, gi: 65, defaultUnit: '1 plate (150g)', defaultGrams: 150, keywords: 'fuchka phuchka'),
    FoodItem(nameEn: 'Digestive Biscuit', nameBn: 'বিস্কুট', category: 'Snacks', caloriesPer100g: 480, carbsG: 66.0, proteinG: 7.0, fatG: 21.0, fiberG: 3.5, sodiumMg: 450, gi: 62, defaultUnit: '2 pieces (28g)', defaultGrams: 28, keywords: 'biscuit cookie'),
    FoodItem(nameEn: 'Cooking Oil (Soybean / Olive)', nameBn: 'রান্নার তেল', category: 'Snacks', caloriesPer100g: 884, carbsG: 0.0, proteinG: 0.0, fatG: 100.0, fiberG: 0.0, sodiumMg: 0, gi: 0, defaultUnit: '1 tbsp (14g)', defaultGrams: 14, keywords: 'oil tel olive soybean mustard'),
    FoodItem(nameEn: 'Honey (Modhu)', nameBn: 'মধু', category: 'Snacks', caloriesPer100g: 304, carbsG: 82.4, proteinG: 0.3, fatG: 0.0, fiberG: 0.2, sodiumMg: 4, gi: 58, defaultUnit: '1 tbsp (21g)', defaultGrams: 21, keywords: 'honey modhu'),
    FoodItem(nameEn: 'Sugar (Chini)', nameBn: 'চিনি', category: 'Snacks', caloriesPer100g: 387, carbsG: 100.0, proteinG: 0.0, fatG: 0.0, fiberG: 0.0, sodiumMg: 1, gi: 65, defaultUnit: '1 tsp (5g)', defaultGrams: 5, keywords: 'sugar chini'),
    FoodItem(nameEn: 'Chia Seeds', nameBn: 'চিয়া সিডস', category: 'Snacks', caloriesPer100g: 486, carbsG: 42.1, proteinG: 16.5, fatG: 30.7, fiberG: 34.4, sodiumMg: 16, gi: 1, defaultUnit: '1 tbsp (12g)', defaultGrams: 12, keywords: 'chia seeds'),
    FoodItem(nameEn: 'Peanut Butter', nameBn: 'পিনাট বাটার', category: 'Snacks', caloriesPer100g: 588, carbsG: 20.0, proteinG: 25.0, fatG: 50.0, fiberG: 6.0, sodiumMg: 420, gi: 14, defaultUnit: '1 tbsp (16g)', defaultGrams: 16, keywords: 'peanut butter'),
  ];
}
