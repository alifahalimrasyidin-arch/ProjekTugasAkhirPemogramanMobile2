import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';
import '../data/plant_store.dart';
import '../data/profile_store.dart';
import '../services/auth_service.dart';
import '../services/weather_service.dart';
import '../models/care_rules.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/change_password_dialog.dart';
import '../widgets/feature_card.dart';
import '../widgets/garden_hero.dart';
import 'explore_page.dart';
import 'login_page.dart';
import 'monitoring_page.dart';
import 'recap_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isNotifOn = true;

  @override
  void initState() {
    super.initState();
    weatherStore.init();
  }

  Widget _avatar(double radius) {
    final bytes = profileStore.photoBytes;
    final url = profileStore.photoUrl;
    ImageProvider? image;
    if (bytes != null) {
      image = MemoryImage(bytes);
    } else if (url != null) {
      image = NetworkImage(url);
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      backgroundImage: image,
      child: image == null
          ? Icon(Icons.person, size: radius, color: Colors.white)
          : null,
    );
  }

  void _showProfileSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => ListenableBuilder(
        listenable: profileStore,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: _changePhoto,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    _avatar(44),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Icon(Icons.camera_alt,
                          color: AppColors.primary, size: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(profileStore.name,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800)),
              Text(profileStore.email,
                  style: TextStyle(color: context.muted)),
              const SizedBox(height: 16),
              _sheetTile(Icons.person_outline, 'Ubah data diri', 'Nama',
                  _editProfile),
              // Akun yang hanya masuk lewat Google tidak punya kata sandi.
              if (authService.hasPassword)
                _sheetTile(Icons.lock_outline, 'Ubah kata sandi', null,
                    _changePassword),
              _sheetTile(Icons.logout, 'Keluar', null, _logout, danger: true),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _changePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.camera_alt_outlined, color: context.accent),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading:
                  Icon(Icons.photo_library_outlined, color: context.accent),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final picked = await ImagePicker()
        .pickImage(source: source, maxWidth: 480, imageQuality: 70);
    if (picked == null) return;
    final saved = await profileStore.setPhoto(picked.path);
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto terlalu besar. Coba foto lain.')),
      );
    }
  }

  Future<void> _editProfile() async {
    final nameC = TextEditingController(text: profileStore.name);
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah data diri'),
        content: Form(
          key: formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameC,
                decoration: const InputDecoration(labelText: 'Nama'),
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return 'Nama wajib diisi';
                  if (t.length < 2) return 'Nama terlalu pendek';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: profileStore.email,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  helperText: 'Email tidak dapat diubah',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(context, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (saved != true || !mounted) return;

    final name = nameC.text.trim();
    if (name == profileStore.name) return; // tidak ada perubahan

    final yes = await showConfirmDialog(
      context,
      icon: Icons.person_outline,
      title: 'Simpan perubahan?',
      text: 'Namamu akan diubah menjadi:',
      content: Text(name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      yesLabel: 'Ya, simpan',
    );
    if (!yes || !mounted) return;

    try {
      await authService.updateName(name);
      profileStore.setName(name);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data diri berhasil diperbarui.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    }
  }

  Future<void> _changePassword() => showChangePasswordDialog(context);

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu akan kembali ke halaman masuk.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await authService.signOut();
    profileStore.clear();
    plantStore.clear();
    if (!mounted) return;
    // Hapus semua halaman dari tumpukan, lalu buka halaman masuk.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => LoginPage()),
      (route) => false,
    );
  }

  Widget _settingItem(IconData icon, String label, Widget control) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: context.accent),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(label,
                      style: const TextStyle(fontWeight: FontWeight.w600))),
            ],
          ),
          const SizedBox(height: 6),
          control,
        ],
      ),
    );
  }

  Widget _settingsDrawer() {
    return Drawer(
      width: MediaQuery.of(context).size.width * 0.5,
      backgroundColor: context.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pengaturan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              _settingItem(
                Icons.dark_mode_outlined,
                'Tema gelap',
                Switch(
                  value: context.isDark,
                  activeTrackColor: AppColors.primary,
                  onChanged: (v) =>
                      themeMode.value = v ? ThemeMode.dark : ThemeMode.light,
                ),
              ),
              Divider(color: context.line),
              _settingItem(
                Icons.notifications_none,
                'Notifikasi',
                Switch(
                  value: _isNotifOn,
                  activeTrackColor: AppColors.primary,
                  onChanged: (v) => setState(() => _isNotifOn = v),
                ),
              ),
              Divider(color: context.line),
              _settingItem(
                Icons.language,
                'Bahasa',
                Text('Indonesia', style: TextStyle(color: context.muted)),
              ),
              Divider(color: context.line),
              _settingItem(
                Icons.location_on_outlined,
                'Lokasi cuaca',
                ListenableBuilder(
                  listenable: weatherStore,
                  builder: (context, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        weatherStore.usingGps
                            ? '${weatherStore.city} (lokasi HP)'
                            : weatherStore.city,
                        style: TextStyle(color: context.muted, fontSize: 12),
                      ),
                      InkWell(
                        onTap: _useGps,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            'Pakai lokasi HP',
                            style: TextStyle(
                              color: context.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _changeCity,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            'Cari kota',
                            style: TextStyle(
                              color: context.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetTile(
    IconData icon,
    String title,
    String? subtitle,
    VoidCallback onTap, {
    bool danger = false,
  }) {
    return ListTile(
      leading: Icon(icon, color: danger ? AppColors.danger : context.accent),
      title: Text(title,
          style: TextStyle(color: danger ? AppColors.danger : null)),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: context.bg,
      endDrawer: _settingsDrawer(),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [context.tint, context.bg],
            stops: const [0, 0.4],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListenableBuilder(
                            listenable: profileStore,
                            builder: (context, _) => Text(
                              'Hi ${profileStore.name},',
                              style: TextStyle(color: context.muted),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text('Mari kita lihat kebunmu',
                              style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: context.ink)),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _showProfileSheet,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: ListenableBuilder(
                          listenable: profileStore,
                          builder: (context, _) => _avatar(16),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.settings_outlined, color: context.ink),
                      onPressed: () =>
                          _scaffoldKey.currentState?.openEndDrawer(),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ListenableBuilder(
                  listenable: plantStore,
                  builder: (context, _) => _weeklyCard(),
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: weatherStore,
                  builder: (context, _) => _weatherTile(),
                ),
                const SizedBox(height: 28),
                Text('Lakukan aktivitasmu',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.ink)),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: plantStore,
                  builder: (context, _) => _featureSection(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _useGps() async {
    Navigator.pop(context); // tutup panel pengaturan
    final error = await weatherStore.useDeviceLocation();
    if (!mounted || error == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  Future<void> _changeCity() async {
    Navigator.pop(context); // tutup panel pengaturan
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lokasi cuaca'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Nama kota, misalnya Bandung'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Cari'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Mencari "$name"...')),
    );
    final error = await weatherStore.setCity(name);
    if (!mounted || error == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  Widget _weatherTile() {
    final w = weatherStore.today;
    IconData icon = Icons.cloud_outlined;
    String title = weatherStore.city;
    String detail;
    if (w == null) {
      title = 'Cuaca';
      detail = weatherStore.loading
          ? 'Memuat cuaca...'
          : (weatherStore.error ?? 'Cuaca belum tersedia.');
    } else {
      detail = '${w.tempMax.round()}°C, peluang hujan ${w.rainChance}%';
      if (w.rainy) {
        icon = Icons.water_drop_outlined;
      } else if (w.hot) {
        icon = Icons.wb_sunny_outlined;
      }
    }

    // Warna latar mengikuti cuaca: biru kalau hujan, kuning kalau panas.
    final dark = context.isDark;
    final Color tone;
    final List<Color> bg;
    if (w != null && w.rainy) {
      tone = const Color(0xFF3B82C4);
      bg = dark
          ? const [Color(0xFF1B3550), Color(0xFF17283A)]
          : const [Color(0xFFDDEEFF), Color(0xFFF1F8FF)];
    } else if (w != null && w.hot) {
      tone = const Color(0xFFE59A1F);
      bg = dark
          ? const [Color(0xFF4A3A16), Color(0xFF2A2212)]
          : const [Color(0xFFFFEFC9), Color(0xFFFFF9E8)];
    } else {
      tone = context.accent;
      bg = dark
          ? const [Color(0xFF1F3A2B), Color(0xFF17261E)]
          : const [Color(0xFFDDF1E3), Color(0xFFF3FAF5)];
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: bg,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: tone),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        color: context.ink, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(detail,
                    style: TextStyle(color: context.muted, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _weeklyCard() {
    final today = DateTime.now();
    final days = [
      for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i)),
    ];
    final counts = [for (final d in days) plantStore.activityOn(d)];
    return GardenHero(days: days, counts: counts);
  }

  void _open(Widget page) => Navigator.push(
      context, MaterialPageRoute(builder: (context) => page));

  /// Tiga tombol fitur. Infonya diambil langsung dari data kebun.
  Widget _featureSection() {
    final plants = plantStore.plants;
    final harvestReady = plants.where((p) => p.canHarvest || p.canPick).length;
    final moveReady = plants.where((p) => p.semaiReady).length;

    return Column(
      children: [
        FeatureCard(
          icon: Icons.grass,
          title: 'Monitoring Kebun',
          subtitle: 'Pantau dan kelola semua tanamanmu',
          colors: const [Color(0xFF1B7448), Color(0xFF47B26F)],
          chips: [
            FeatureChip(Icons.spa_outlined,
                plants.isEmpty ? 'Belum ada tanaman' : '${plants.length} tanaman'),
            if (harvestReady > 0)
              FeatureChip(Icons.content_cut, '$harvestReady siap panen'),
            if (moveReady > 0)
              FeatureChip(Icons.move_up, '$moveReady siap pindah tanam'),
          ],
          onTap: () => _open(MonitoringPage()),
        ),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: FeatureCard(
                  compact: true,
                  icon: Icons.insights_outlined,
                  title: 'Rekap Kita',
                  subtitle: 'Lihat perkembangan kebunmu',
                  colors: const [Color(0xFFFFD670), Color(0xFFF4A63A)],
                  foreground: const Color(0xFF3A2500),
                  chips: [
                    FeatureChip(Icons.edit_note,
                        '${plantStore.totalCareActions} catatan'),
                    FeatureChip(Icons.agriculture_outlined,
                        '${plantStore.totalHarvests} panen'),
                  ],
                  onTap: () => _open(RecapPage()),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: FeatureCard(
                  compact: true,
                  icon: Icons.explore_outlined,
                  title: 'Jelajah',
                  subtitle: 'Pindai tanaman dan belajar berkebun',
                  colors: const [Color(0xFF245F8A), Color(0xFF30A0B4)],
                  chips: const [
                    FeatureChip(Icons.auto_awesome, 'Pindai AI'),
                  ],
                  onTap: () => _open(ExplorePage()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}