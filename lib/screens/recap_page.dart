import 'package:flutter/material.dart';
import '../data/plant_store.dart';
import '../data/profile_store.dart';
import '../data/recap_summary.dart';
import '../models/media_records.dart';
import '../models/plant.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_viewer.dart';
import 'plant_detail_page.dart';
import 'recap_story_page.dart';

const _blue = Color(0xFF3B82A0);
const _amber = Color(0xFFB7791F);

class RecapPage extends StatefulWidget {
  const RecapPage({super.key});

  @override
  State<RecapPage> createState() => _RecapPageState();
}

class _RecapPageState extends State<RecapPage> {
  String _selectedFilter = 'Bulan Ini';
  final List<String> _filters = ['Minggu Ini', 'Bulan Ini', 'Tahun Ini'];

  /// Kotak pencapaian yang sedang dibuka: 0 tanaman, 1 perawatan,
  /// 2 panen, 3 tanaman mati.
  int _selectedStat = 0;

  int get _days => _selectedFilter == 'Minggu Ini'
      ? 7
      : (_selectedFilter == 'Bulan Ini' ? 30 : 365);

  Future<void> _playRecapStory() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            RecapStoryPage(periodLabel: _selectedFilter, days: _days),
      ),
    );
    if (!mounted) return;
    // Setelah rekap dilihat, pencapaian terbuka untuk hari ini.
    plantStore.markRecapViewed();
  }

  List<PhotoEntry> _recentPhotos() =>
      plantStore.photos.reversed.take(12).toList();

  String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        elevation: 0,
        title: const Text('Rekap Kita'),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([plantStore, profileStore]),
        builder: (context, _) {
          final summary = RecapSummary.compute(_days);
          final hasPhotos = plantStore.photos.isNotEmpty;
          final unlocked = plantStore.recapUnlockedToday;
          final moments = !hasPhotos
              ? <PhotoEntry>[]
              : (summary.photos.isNotEmpty ? summary.photos : _recentPhotos());

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasPhotos) ...[
                  _greeting(),
                  const SizedBox(height: 16),
                ],
                hasPhotos ? _photoHero(summary) : _plainHero(),
                if (hasPhotos && moments.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  _sectionTitle('Momen kebunmu'),
                  const SizedBox(height: 12),
                  _momentsRow(moments),
                ],
                if (hasPhotos && summary.favorite != null) ...[
                  const SizedBox(height: 28),
                  _sectionTitle('Tanaman favorit'),
                  const SizedBox(height: 12),
                  _favoriteCard(summary),
                ],
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 450),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SizeTransition(sizeFactor: anim, child: child),
                  ),
                  child: unlocked
                      ? _achievements(summary)
                      : const SizedBox(key: ValueKey('locked'), width: double.infinity),
                ),
                const SizedBox(height: 50),
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Bagian atas
  // ---------------------------------------------------------------------

  Widget _sectionTitle(String text) => Text(text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800));

  Widget _greeting() {
    final bytes = profileStore.photoBytes;
    final url = profileStore.photoUrl;
    ImageProvider? image;
    if (bytes != null) {
      image = MemoryImage(bytes);
    } else if (url != null) {
      image = NetworkImage(url);
    }
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primary,
          backgroundImage: image,
          child: image == null
              ? const Icon(Icons.person, color: Colors.white)
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Halo, ${profileStore.name}',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              Text('Ini perjalanan kebunmu',
                  style: TextStyle(color: context.muted, fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }

  /// Tampilan awal (belum ada foto): kartu hijau dengan pilihan periode.
  Widget _plainHero() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.dark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.3),
              blurRadius: 10,
              spreadRadius: 2,
              offset: const Offset(0, 5))
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.white, size: 50),
          const SizedBox(height: 15),
          const Text(
            'Lihat perjalanan kebunmu',
            style: TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            decoration: BoxDecoration(
              color: context.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedFilter,
                isExpanded: true,
                icon: Icon(Icons.arrow_drop_down, color: context.accent),
                items: _filters
                    .map((v) => DropdownMenuItem<String>(
                          value: v,
                          child: Text(v,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _selectedFilter = v!),
              ),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _playRecapStory,
            icon: Icon(Icons.play_circle_fill, color: context.accent),
            label: Text('Putar rekap $_selectedFilter',
                style: TextStyle(
                    color: context.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.surface,
              padding:
                  const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30)),
            ),
          ),
        ],
      ),
    );
  }

  /// Tampilan setelah ada foto: kolase foto sebagai latar kartu.
  Widget _photoHero(RecapSummary s) {
    final shown = (s.photos.isNotEmpty ? s.photos : _recentPhotos()).take(4).toList();
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Positioned.fill(
            child: Row(
              children: [
                for (final p in shown)
                  Expanded(
                    child: Image.memory(p.bytes,
                        fit: BoxFit.cover,
                        height: double.infinity,
                        gaplessPlayback: true),
                  ),
              ],
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.dark.withValues(alpha: 0.55),
                    AppColors.dark.withValues(alpha: 0.93),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome, color: Colors.white, size: 14),
                      SizedBox(width: 6),
                      Text('REKAP KEBUNMU',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2)),
                    ],
                  ),
                ),
                const SizedBox(height: 70),
                const Text('Lihat perjalanan\nkebunmu',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        height: 1.1)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in _filters)
                      GestureDetector(
                        onTap: () => setState(() => _selectedFilter = f),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: f == _selectedFilter
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(f,
                              style: TextStyle(
                                  color: f == _selectedFilter
                                      ? AppColors.dark
                                      : Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _playRecapStory,
                    icon: const Icon(Icons.play_circle_fill,
                        color: AppColors.dark),
                    label: Text('Putar rekap $_selectedFilter',
                        style: const TextStyle(
                            color: AppColors.dark,
                            fontWeight: FontWeight.w800)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _momentsRow(List<PhotoEntry> moments) {
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: moments.length,
        separatorBuilder: (context, i) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final p = moments[i];
          return GestureDetector(
            onTap: () => openPhotoViewer(context, moments, i),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                width: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(p.bytes,
                        fit: BoxFit.cover, gaplessPlayback: true),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.center,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.75),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(p.plantName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14)),
                          Text(_date(p.at),
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 11.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _favoriteCard(RecapSummary s) {
    final plant = s.favorite!;
    final photo = s.favoritePhoto;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PlantDetailPage(plant: plant)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 190,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (photo != null)
                Image.memory(photo.bytes,
                    fit: BoxFit.cover, gaplessPlayback: true)
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [plant.category.color, AppColors.dark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Icon(plant.category.icon,
                      size: 90, color: Colors.white.withValues(alpha: 0.25)),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.8),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5557A),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.favorite, color: Colors.white, size: 14),
                      SizedBox(width: 5),
                      Text('Favoritmu',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(plant.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text(
                        'Dirawat ${s.favoriteCount} kali, paling sering di periode ini',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Pencapaian
  // ---------------------------------------------------------------------

  Widget _achievements(RecapSummary s) {
    return Column(
      key: const ValueKey('achievements'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(child: _sectionTitle('Pencapaianmu')),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: context.tint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(_selectedFilter,
                  style: TextStyle(
                      color: context.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _statTile(0, Icons.eco, 'Total tanaman', s.caredPlants.length,
                AppColors.primary),
            const SizedBox(width: 12),
            _statTile(1, Icons.water_drop, 'Aksi perawatan', s.careActions, _blue),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _statTile(2, Icons.emoji_events, 'Panen berhasil',
                s.harvests.length, AppColors.harvest),
            const SizedBox(width: 12),
            _statTile(3, Icons.heart_broken_outlined, 'Tanaman mati',
                s.deaths.length, AppColors.danger),
          ],
        ),
        const SizedBox(height: 22),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(
            key: ValueKey('$_selectedStat-$_selectedFilter'),
            child: _detail(s),
          ),
        ),
      ],
    );
  }

  Widget _statTile(
      int index, IconData icon, String label, int value, Color color) {
    final selected = _selectedStat == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedStat = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: context.isDark ? 0.22 : 0.12)
                : context.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: selected ? color : context.line,
                width: selected ? 1.8 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const Spacer(),
                  Icon(
                    selected
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.chevron_right_rounded,
                    color: selected ? color : context.muted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: value),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOut,
                builder: (context, v, _) => Text('$v',
                    style: const TextStyle(
                        fontSize: 30, fontWeight: FontWeight.w900)),
              ),
              Text(label,
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detail(RecapSummary s) {
    switch (_selectedStat) {
      case 0:
        return _plantsDetail(s);
      case 1:
        return _careDetail(s);
      case 2:
        return _harvestDetail(s);
      default:
        return _deathDetail(s);
    }
  }

  Widget _emptyNote(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.muted, fontSize: 13.5)),
        ),
      );

  Widget _thumb(PhotoEntry? photo, IconData icon, Color color) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 56,
        height: 56,
        child: photo != null
            ? Image.memory(photo.bytes, fit: BoxFit.cover, gaplessPlayback: true)
            : Container(
                color: color,
                child: Icon(icon, color: Colors.white),
              ),
      ),
    );
  }

  Widget _card({
    required Widget leading,
    required String title,
    required String subtitle,
    String? trailing,
    Color? accent,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: accent?.withValues(alpha: 0.45) ?? context.line),
            ),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: context.muted, fontSize: 12.5, height: 1.3)),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  Text(trailing,
                      style: TextStyle(
                          color: accent ?? context.muted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Total tanaman: card tanaman yang dirawat ---
  Widget _plantsDetail(RecapSummary s) {
    if (s.caredPlants.isEmpty) {
      return _emptyNote('Belum ada tanaman yang dirawat pada periode ini.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Tanaman yang kamu rawat'),
        const SizedBox(height: 12),
        for (final p in s.caredPlants)
          _card(
            leading: _thumb(
                plantStore.latestPhotoOf(p.id), p.category.icon, p.category.color),
            title: p.name,
            subtitle: '${p.type}, ${p.category.label}',
            trailing: '${s.careCounts[p.id] ?? 0} aksi',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => PlantDetailPage(plant: p)),
            ),
          ),
      ],
    );
  }

  // --- Aksi perawatan: rincian per jenis + tanaman kurang diperhatikan ---
  Widget _careDetail(RecapSummary s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Aksi perawatan'),
        const SizedBox(height: 12),
        if (s.careStats.isEmpty)
          _emptyNote('Belum ada aksi perawatan pada periode ini.')
        else
          for (final c in s.careStats)
            _card(
              leading: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _blue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(careKindIcon(c.kind), color: _blue),
              ),
              title: careKindLabel(c.kind),
              subtitle:
                  'Terakhir ${_date(c.lastAt)}, ${c.plantNames.take(3).join(', ')}${c.plantNames.length > 3 ? ' dan lainnya' : ''}',
              trailing: '${c.count}x',
              accent: _blue,
            ),
        if (s.neglected.isNotEmpty) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: _amber, size: 20),
              const SizedBox(width: 6),
              _sectionTitle('Perlu perhatian'),
            ],
          ),
          const SizedBox(height: 4),
          Text('Tanaman ini sudah lama tidak dirawat.',
              style: TextStyle(color: context.muted, fontSize: 13)),
          const SizedBox(height: 12),
          for (final n in s.neglected)
            _card(
              leading: _thumb(plantStore.latestPhotoOf(n.plant.id),
                  Icons.warning_amber_rounded, _amber),
              title: n.plant.name,
              subtitle: n.never
                  ? 'Belum pernah dirawat sejak ditanam ${n.daysSince} hari lalu'
                  : 'Terakhir dirawat ${n.daysSince} hari lalu',
              trailing: '${n.daysSince} hari',
              accent: _amber,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => PlantDetailPage(plant: n.plant)),
              ),
            ),
        ] else if (plantStore.plants.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.check_circle, color: context.accent, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Semua tanamanmu terawat dengan baik.',
                    style: TextStyle(color: context.accent, fontSize: 13.5)),
              ),
            ],
          ),
        ],
      ],
    );
  }

  // --- Panen berhasil: card data panen ---
  Widget _harvestDetail(RecapSummary s) {
    if (s.harvests.isEmpty) {
      return _emptyNote('Belum ada panen pada periode ini.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Panen berhasil'),
        const SizedBox(height: 12),
        for (final h in s.harvests)
          _card(
            leading: _thumb(
                h.plantId != null
                    ? plantStore.latestPhotoOf(h.plantId!)
                    : plantStore.latestPhotoByName(h.name, h.type),
                Icons.emoji_events,
                AppColors.harvest),
            title: h.name,
            subtitle: '${h.type}, ${h.how}',
            trailing: _date(h.at),
            accent: AppColors.harvest,
          ),
      ],
    );
  }

  // --- Tanaman mati: dihapus setelah minimal hari ke-7 ---
  Widget _deathDetail(RecapSummary s) {
    if (s.deaths.isEmpty) {
      return _emptyNote('Belum ada tanaman mati pada periode ini.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Tanaman mati'),
        const SizedBox(height: 12),
        for (final d in s.deaths)
          _card(
            leading: _thumb(plantStore.latestPhotoOf(d.plantId),
                Icons.heart_broken_outlined, AppColors.danger),
            title: d.name,
            subtitle:
                '${d.type}, dirawat ${d.careDays} hari dengan ${d.careCount} aksi',
            trailing: _date(d.at),
            accent: AppColors.danger,
          ),
      ],
    );
  }
}