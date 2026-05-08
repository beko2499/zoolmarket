import 'package:flutter/material.dart';

class Country {
  final String name;
  final String nameAr;
  final String code;
  final String dialCode;
  final String flag;

  const Country({
    required this.name,
    required this.nameAr,
    required this.code,
    required this.dialCode,
    required this.flag,
  });
}

const List<Country> allCountries = [
  Country(name: 'Sudan', nameAr: 'السودان', code: 'SD', dialCode: '+249', flag: '🇸🇩'),
  Country(name: 'Saudi Arabia', nameAr: 'السعودية', code: 'SA', dialCode: '+966', flag: '🇸🇦'),
  Country(name: 'Egypt', nameAr: 'مصر', code: 'EG', dialCode: '+20', flag: '🇪🇬'),
  Country(name: 'UAE', nameAr: 'الإمارات', code: 'AE', dialCode: '+971', flag: '🇦🇪'),
  Country(name: 'Iraq', nameAr: 'العراق', code: 'IQ', dialCode: '+964', flag: '🇮🇶'),
  Country(name: 'Jordan', nameAr: 'الأردن', code: 'JO', dialCode: '+962', flag: '🇯🇴'),
  Country(name: 'Libya', nameAr: 'ليبيا', code: 'LY', dialCode: '+218', flag: '🇱🇾'),
  Country(name: 'Morocco', nameAr: 'المغرب', code: 'MA', dialCode: '+212', flag: '🇲🇦'),
  Country(name: 'Tunisia', nameAr: 'تونس', code: 'TN', dialCode: '+216', flag: '🇹🇳'),
  Country(name: 'Algeria', nameAr: 'الجزائر', code: 'DZ', dialCode: '+213', flag: '🇩🇿'),
  Country(name: 'Palestine', nameAr: 'فلسطين', code: 'PS', dialCode: '+970', flag: '🇵🇸'),
  Country(name: 'Lebanon', nameAr: 'لبنان', code: 'LB', dialCode: '+961', flag: '🇱🇧'),
  Country(name: 'Syria', nameAr: 'سوريا', code: 'SY', dialCode: '+963', flag: '🇸🇾'),
  Country(name: 'Kuwait', nameAr: 'الكويت', code: 'KW', dialCode: '+965', flag: '🇰🇼'),
  Country(name: 'Qatar', nameAr: 'قطر', code: 'QA', dialCode: '+974', flag: '🇶🇦'),
  Country(name: 'Bahrain', nameAr: 'البحرين', code: 'BH', dialCode: '+973', flag: '🇧🇭'),
  Country(name: 'Oman', nameAr: 'عمان', code: 'OM', dialCode: '+968', flag: '🇴🇲'),
  Country(name: 'Yemen', nameAr: 'اليمن', code: 'YE', dialCode: '+967', flag: '🇾🇪'),
  Country(name: 'Somalia', nameAr: 'الصومال', code: 'SO', dialCode: '+252', flag: '🇸🇴'),
  Country(name: 'Mauritania', nameAr: 'موريتانيا', code: 'MR', dialCode: '+222', flag: '🇲🇷'),
  Country(name: 'Djibouti', nameAr: 'جيبوتي', code: 'DJ', dialCode: '+253', flag: '🇩🇯'),
  Country(name: 'Comoros', nameAr: 'جزر القمر', code: 'KM', dialCode: '+269', flag: '🇰🇲'),
  Country(name: 'Chad', nameAr: 'تشاد', code: 'TD', dialCode: '+235', flag: '🇹🇩'),
  Country(name: 'Eritrea', nameAr: 'إريتريا', code: 'ER', dialCode: '+291', flag: '🇪🇷'),
  Country(name: 'Ethiopia', nameAr: 'إثيوبيا', code: 'ET', dialCode: '+251', flag: '🇪🇹'),
  Country(name: 'South Sudan', nameAr: 'جنوب السودان', code: 'SS', dialCode: '+211', flag: '🇸🇸'),
  Country(name: 'Kenya', nameAr: 'كينيا', code: 'KE', dialCode: '+254', flag: '🇰🇪'),
  Country(name: 'Uganda', nameAr: 'أوغندا', code: 'UG', dialCode: '+256', flag: '🇺🇬'),
  Country(name: 'Tanzania', nameAr: 'تنزانيا', code: 'TZ', dialCode: '+255', flag: '🇹🇿'),
  Country(name: 'Nigeria', nameAr: 'نيجيريا', code: 'NG', dialCode: '+234', flag: '🇳🇬'),
  Country(name: 'South Africa', nameAr: 'جنوب أفريقيا', code: 'ZA', dialCode: '+27', flag: '🇿🇦'),
  Country(name: 'Ghana', nameAr: 'غانا', code: 'GH', dialCode: '+233', flag: '🇬🇭'),
  Country(name: 'Turkey', nameAr: 'تركيا', code: 'TR', dialCode: '+90', flag: '🇹🇷'),
  Country(name: 'Iran', nameAr: 'إيران', code: 'IR', dialCode: '+98', flag: '🇮🇷'),
  Country(name: 'Pakistan', nameAr: 'باكستان', code: 'PK', dialCode: '+92', flag: '🇵🇰'),
  Country(name: 'India', nameAr: 'الهند', code: 'IN', dialCode: '+91', flag: '🇮🇳'),
  Country(name: 'Bangladesh', nameAr: 'بنغلاديش', code: 'BD', dialCode: '+880', flag: '🇧🇩'),
  Country(name: 'Indonesia', nameAr: 'إندونيسيا', code: 'ID', dialCode: '+62', flag: '🇮🇩'),
  Country(name: 'Malaysia', nameAr: 'ماليزيا', code: 'MY', dialCode: '+60', flag: '🇲🇾'),
  Country(name: 'China', nameAr: 'الصين', code: 'CN', dialCode: '+86', flag: '🇨🇳'),
  Country(name: 'Japan', nameAr: 'اليابان', code: 'JP', dialCode: '+81', flag: '🇯🇵'),
  Country(name: 'South Korea', nameAr: 'كوريا الجنوبية', code: 'KR', dialCode: '+82', flag: '🇰🇷'),
  Country(name: 'Philippines', nameAr: 'الفلبين', code: 'PH', dialCode: '+63', flag: '🇵🇭'),
  Country(name: 'Thailand', nameAr: 'تايلاند', code: 'TH', dialCode: '+66', flag: '🇹🇭'),
  Country(name: 'Vietnam', nameAr: 'فيتنام', code: 'VN', dialCode: '+84', flag: '🇻🇳'),
  Country(name: 'Afghanistan', nameAr: 'أفغانستان', code: 'AF', dialCode: '+93', flag: '🇦🇫'),
  Country(name: 'United States', nameAr: 'أمريكا', code: 'US', dialCode: '+1', flag: '🇺🇸'),
  Country(name: 'Canada', nameAr: 'كندا', code: 'CA', dialCode: '+1', flag: '🇨🇦'),
  Country(name: 'Mexico', nameAr: 'المكسيك', code: 'MX', dialCode: '+52', flag: '🇲🇽'),
  Country(name: 'Brazil', nameAr: 'البرازيل', code: 'BR', dialCode: '+55', flag: '🇧🇷'),
  Country(name: 'Argentina', nameAr: 'الأرجنتين', code: 'AR', dialCode: '+54', flag: '🇦🇷'),
  Country(name: 'Colombia', nameAr: 'كولومبيا', code: 'CO', dialCode: '+57', flag: '🇨🇴'),
  Country(name: 'United Kingdom', nameAr: 'بريطانيا', code: 'GB', dialCode: '+44', flag: '🇬🇧'),
  Country(name: 'Germany', nameAr: 'ألمانيا', code: 'DE', dialCode: '+49', flag: '🇩🇪'),
  Country(name: 'France', nameAr: 'فرنسا', code: 'FR', dialCode: '+33', flag: '🇫🇷'),
  Country(name: 'Italy', nameAr: 'إيطاليا', code: 'IT', dialCode: '+39', flag: '🇮🇹'),
  Country(name: 'Spain', nameAr: 'إسبانيا', code: 'ES', dialCode: '+34', flag: '🇪🇸'),
  Country(name: 'Netherlands', nameAr: 'هولندا', code: 'NL', dialCode: '+31', flag: '🇳🇱'),
  Country(name: 'Belgium', nameAr: 'بلجيكا', code: 'BE', dialCode: '+32', flag: '🇧🇪'),
  Country(name: 'Sweden', nameAr: 'السويد', code: 'SE', dialCode: '+46', flag: '🇸🇪'),
  Country(name: 'Norway', nameAr: 'النرويج', code: 'NO', dialCode: '+47', flag: '🇳🇴'),
  Country(name: 'Denmark', nameAr: 'الدنمارك', code: 'DK', dialCode: '+45', flag: '🇩🇰'),
  Country(name: 'Switzerland', nameAr: 'سويسرا', code: 'CH', dialCode: '+41', flag: '🇨🇭'),
  Country(name: 'Austria', nameAr: 'النمسا', code: 'AT', dialCode: '+43', flag: '🇦🇹'),
  Country(name: 'Poland', nameAr: 'بولندا', code: 'PL', dialCode: '+48', flag: '🇵🇱'),
  Country(name: 'Portugal', nameAr: 'البرتغال', code: 'PT', dialCode: '+351', flag: '🇵🇹'),
  Country(name: 'Greece', nameAr: 'اليونان', code: 'GR', dialCode: '+30', flag: '🇬🇷'),
  Country(name: 'Russia', nameAr: 'روسيا', code: 'RU', dialCode: '+7', flag: '🇷🇺'),
  Country(name: 'Ukraine', nameAr: 'أوكرانيا', code: 'UA', dialCode: '+380', flag: '🇺🇦'),
  Country(name: 'Romania', nameAr: 'رومانيا', code: 'RO', dialCode: '+40', flag: '🇷🇴'),
  Country(name: 'Czech Republic', nameAr: 'التشيك', code: 'CZ', dialCode: '+420', flag: '🇨🇿'),
  Country(name: 'Hungary', nameAr: 'المجر', code: 'HU', dialCode: '+36', flag: '🇭🇺'),
  Country(name: 'Australia', nameAr: 'أستراليا', code: 'AU', dialCode: '+61', flag: '🇦🇺'),
  Country(name: 'New Zealand', nameAr: 'نيوزيلندا', code: 'NZ', dialCode: '+64', flag: '🇳🇿'),
  Country(name: 'Singapore', nameAr: 'سنغافورة', code: 'SG', dialCode: '+65', flag: '🇸🇬'),
  Country(name: 'Sri Lanka', nameAr: 'سريلانكا', code: 'LK', dialCode: '+94', flag: '🇱🇰'),
  Country(name: 'Nepal', nameAr: 'نيبال', code: 'NP', dialCode: '+977', flag: '🇳🇵'),
  Country(name: 'Myanmar', nameAr: 'ميانمار', code: 'MM', dialCode: '+95', flag: '🇲🇲'),
  Country(name: 'Cambodia', nameAr: 'كمبوديا', code: 'KH', dialCode: '+855', flag: '🇰🇭'),
  Country(name: 'Laos', nameAr: 'لاوس', code: 'LA', dialCode: '+856', flag: '🇱🇦'),
  Country(name: 'Mongolia', nameAr: 'منغوليا', code: 'MN', dialCode: '+976', flag: '🇲🇳'),
  Country(name: 'Uzbekistan', nameAr: 'أوزبكستان', code: 'UZ', dialCode: '+998', flag: '🇺🇿'),
  Country(name: 'Kazakhstan', nameAr: 'كازاخستان', code: 'KZ', dialCode: '+7', flag: '🇰🇿'),
  Country(name: 'Cameroon', nameAr: 'الكاميرون', code: 'CM', dialCode: '+237', flag: '🇨🇲'),
  Country(name: 'Senegal', nameAr: 'السنغال', code: 'SN', dialCode: '+221', flag: '🇸🇳'),
  Country(name: 'Mali', nameAr: 'مالي', code: 'ML', dialCode: '+223', flag: '🇲🇱'),
  Country(name: 'Niger', nameAr: 'النيجر', code: 'NE', dialCode: '+227', flag: '🇳🇪'),
  Country(name: 'Rwanda', nameAr: 'رواندا', code: 'RW', dialCode: '+250', flag: '🇷🇼'),
  Country(name: 'Mozambique', nameAr: 'موزمبيق', code: 'MZ', dialCode: '+258', flag: '🇲🇿'),
  Country(name: 'Angola', nameAr: 'أنغولا', code: 'AO', dialCode: '+244', flag: '🇦🇴'),
  Country(name: 'Congo', nameAr: 'الكونغو', code: 'CD', dialCode: '+243', flag: '🇨🇩'),
  Country(name: 'Ivory Coast', nameAr: 'ساحل العاج', code: 'CI', dialCode: '+225', flag: '🇨🇮'),
  Country(name: 'Madagascar', nameAr: 'مدغشقر', code: 'MG', dialCode: '+261', flag: '🇲🇬'),
  Country(name: 'Zambia', nameAr: 'زامبيا', code: 'ZM', dialCode: '+260', flag: '🇿🇲'),
  Country(name: 'Zimbabwe', nameAr: 'زيمبابوي', code: 'ZW', dialCode: '+263', flag: '🇿🇼'),
  Country(name: 'Botswana', nameAr: 'بوتسوانا', code: 'BW', dialCode: '+267', flag: '🇧🇼'),
  Country(name: 'Namibia', nameAr: 'ناميبيا', code: 'NA', dialCode: '+264', flag: '🇳🇦'),
  Country(name: 'Cuba', nameAr: 'كوبا', code: 'CU', dialCode: '+53', flag: '🇨🇺'),
  Country(name: 'Chile', nameAr: 'تشيلي', code: 'CL', dialCode: '+56', flag: '🇨🇱'),
  Country(name: 'Peru', nameAr: 'بيرو', code: 'PE', dialCode: '+51', flag: '🇵🇪'),
  Country(name: 'Venezuela', nameAr: 'فنزويلا', code: 'VE', dialCode: '+58', flag: '🇻🇪'),
  Country(name: 'Ecuador', nameAr: 'الإكوادور', code: 'EC', dialCode: '+593', flag: '🇪🇨'),
  Country(name: 'Bolivia', nameAr: 'بوليفيا', code: 'BO', dialCode: '+591', flag: '🇧🇴'),
  Country(name: 'Paraguay', nameAr: 'باراغواي', code: 'PY', dialCode: '+595', flag: '🇵🇾'),
  Country(name: 'Uruguay', nameAr: 'أوروغواي', code: 'UY', dialCode: '+598', flag: '🇺🇾'),
  Country(name: 'Finland', nameAr: 'فنلندا', code: 'FI', dialCode: '+358', flag: '🇫🇮'),
  Country(name: 'Ireland', nameAr: 'أيرلندا', code: 'IE', dialCode: '+353', flag: '🇮🇪'),
  Country(name: 'Croatia', nameAr: 'كرواتيا', code: 'HR', dialCode: '+385', flag: '🇭🇷'),
  Country(name: 'Serbia', nameAr: 'صربيا', code: 'RS', dialCode: '+381', flag: '🇷🇸'),
  Country(name: 'Bulgaria', nameAr: 'بلغاريا', code: 'BG', dialCode: '+359', flag: '🇧🇬'),
  Country(name: 'Slovakia', nameAr: 'سلوفاكيا', code: 'SK', dialCode: '+421', flag: '🇸🇰'),
  Country(name: 'Lithuania', nameAr: 'ليتوانيا', code: 'LT', dialCode: '+370', flag: '🇱🇹'),
  Country(name: 'Latvia', nameAr: 'لاتفيا', code: 'LV', dialCode: '+371', flag: '🇱🇻'),
  Country(name: 'Estonia', nameAr: 'إستونيا', code: 'EE', dialCode: '+372', flag: '🇪🇪'),
  Country(name: 'Georgia', nameAr: 'جورجيا', code: 'GE', dialCode: '+995', flag: '🇬🇪'),
  Country(name: 'Armenia', nameAr: 'أرمينيا', code: 'AM', dialCode: '+374', flag: '🇦🇲'),
  Country(name: 'Azerbaijan', nameAr: 'أذربيجان', code: 'AZ', dialCode: '+994', flag: '🇦🇿'),
  Country(name: 'Israel', nameAr: 'فلسطين المحتلة', code: 'IL', dialCode: '+972', flag: '🇮🇱'),
  Country(name: 'Cyprus', nameAr: 'قبرص', code: 'CY', dialCode: '+357', flag: '🇨🇾'),
  Country(name: 'Malta', nameAr: 'مالطا', code: 'MT', dialCode: '+356', flag: '🇲🇹'),
  Country(name: 'Iceland', nameAr: 'آيسلندا', code: 'IS', dialCode: '+354', flag: '🇮🇸'),
  Country(name: 'Luxembourg', nameAr: 'لوكسمبورغ', code: 'LU', dialCode: '+352', flag: '🇱🇺'),
];

/// Bottom sheet لاختيار الدولة
Future<Country?> showCountryPicker(BuildContext context) {
  return showModalBottomSheet<Country>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => const _CountryPickerSheet(),
  );
}

class _CountryPickerSheet extends StatefulWidget {
  const _CountryPickerSheet();

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  String _search = '';

  List<Country> get _filtered {
    if (_search.isEmpty) return allCountries;
    final q = _search.toLowerCase();
    return allCountries.where((c) =>
      c.name.toLowerCase().contains(q) ||
      c.nameAr.contains(q) ||
      c.dialCode.contains(q) ||
      c.code.toLowerCase().contains(q)
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'اختر رمز الدولة',
            style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          // حقل البحث
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(
                hintText: 'بحث بالاسم أو الرمز...',
                hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                prefixIcon: Icon(Icons.search, color: isDark ? Colors.grey[500] : Colors.grey[400]),
                filled: true,
                fillColor: isDark ? const Color(0xFF2A2A3E) : Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: _filtered.length,
              itemBuilder: (context, i) {
                final c = _filtered[i];
                return ListTile(
                  onTap: () => Navigator.pop(context, c),
                  leading: Text(c.flag, style: const TextStyle(fontSize: 28)),
                  title: Text(
                    c.nameAr,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: Text(
                    c.name,
                    style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[500] : Colors.grey[500]),
                  ),
                  trailing: Text(
                    c.dialCode,
                    style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15,
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
