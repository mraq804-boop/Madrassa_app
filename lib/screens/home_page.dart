import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Main Heading
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: AppColors.primaryGreen,
            ),
            child: Column(
              children: [
                Text(
                  'شعبہ تعلیم، مرکزی جمعیت اہل حدیث',
                  style: GoogleFonts.notoSansArabic(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'سٹی قصور',
                  style: GoogleFonts.notoSansArabic(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          // Leadership Section
          _buildLeadershipSection(context),
          // Messages Section
          _buildMessagesSection(context),
          // Vision & Mission Section
          _buildVisionMissionSection(context),
        ],
      ),
    );
  }

  Widget _buildLeadershipSection(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Leadership',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildLeaderCard(
                  'عبدالرحیم الثمان',
                  'فاضل ام القرای مکه مکرمه',
                  'امیر و ناظم سٹی قصور',
                  Icons.person,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildLeaderCard(
                  'ڈاکٹر عبد الباسط عزیز',
                  'Ph.D اسلامک سٹڈیز\nپنجاب یونیورسٹی، لاہور',
                  'ناظم تعلیم',
                  Icons.school,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderCard(String name, String qualification, String position, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.primaryGreen.withOpacity(0.1),
            child: Icon(icon, color: AppColors.primaryGreen, size: 30),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            qualification,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            position,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.primaryGreen,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesSection(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMessageCard(
            'پیغام امیر',
            'مساجد و مدارس کے تعلیمی نظام کو منظم ، مربوط اور مؤثر تعلیمی فریم ورک میں ڈھال کر قرآن و سنت کی بنیاد پر عصر حاضر کے تقاضوں سے ہم آہنگ ایک ایسی نسل کی تشکیل جو علم ، عمل اور کردار میں ممتاز ہو۔',
            'عبدالرحیم الثمان۔ فاضل ام القرای مکه مکرمه',
            Icons.message,
          ),
          const SizedBox(height: 16),
          _buildMessageCard(
            'ناظم تعلیم کا پیغام',
            'مرکزی تعلیمی پلیٹ فارم کے ذریعے مساجد و مدارس کے تعلیمی نظام کو منظم اور مؤثر بنانا۔ یہ نظام اساتذہ، طلباء، انتظامیہ اور والدین کے لیے سہولت، شفافیت اور تعلیمی معیار کی بہتری کا مؤثر ذریعہ ثابت ہوگا۔',
            'ڈاکٹر عبد الباسط عزیز Ph.D اسلامک سٹڈیز پنجاب یونیورسٹی، لاہور',
            Icons.school,
          ),
        ],
      ),
    );
  }

  Widget _buildMessageCard(String title, String message, String author, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.primaryGreen, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '- $author',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.primaryGreen,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisionMissionSection(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildVisionMissionCard(
            'Vision',
            'مساجد و مدارس کے تعلیمی نظام کو منظم ، مربوط اور مؤثر تعلیمی فریم ورک میں ڈھال کر قرآن و سنت کی بنیاد پر عصر حاضر کے تقاضوں سے ہم آہنگ ایک ایسی نسل کی تشکیل جو علم ، عمل اور کردار میں ممتاز ہو۔',
            Icons.visibility,
          ),
          const SizedBox(height: 16),
          _buildVisionMissionCard(
            'Mission',
            '• مساجد و مدارس کیلئے ایک مشترکہ اور مربوط تعلیمی نظام کا قیام\n'
            '• تعلیمی و انتظامی امور کیلئے واضح پالیسیز اور معیاری طریقہ کار کی تشکیل\n'
            '• اساتذہ اور طلباء کے نظم، راہنمائی اور پیشہ ورانہ ترقی کیلئے مؤثر مینجمنٹ سسٹم\n'
            '• تعلیم کے ساتھ تربیت، اخلاق اور کردار سازی کو انتظام کا لازمی حصہ بنانا\n'
            '• منصفانہ، شفاف اور معیاری امتحانی و جائزہ نظام کا نفاذ',
            Icons.flag,
          ),
        ],
      ),
    );
  }

  Widget _buildVisionMissionCard(String title, String content, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.primaryGreen, size: 24),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
