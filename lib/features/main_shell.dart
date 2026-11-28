import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_typography.dart';
import '../providers/backup_provider.dart';
import '../providers/vehicle_provider.dart';
import '../widgets/search_field.dart';
import 'backup/backup_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'history/history_screen.dart';
import 'settings/settings_screen.dart';
import 'services/add_edit_service_dialog.dart';
import 'services/service_list_screen.dart';
import 'vehicles/add_edit_vehicle_dialog.dart';
import 'vehicles/vehicle_screen.dart';

/// Sidebar navigation item definition.
class SidebarItem {
  const SidebarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String route;
}

/// Main application shell with sidebar navigation, top app bar, and
/// content area.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  static const List<SidebarItem> _items = [
    SidebarItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard,
      label: 'Dashboard',
      route: 'dashboard',
    ),
    SidebarItem(
      icon: Icons.directions_car_outlined,
      activeIcon: Icons.directions_car,
      label: 'Kendaraan',
      route: 'vehicles',
    ),
    SidebarItem(
      icon: Icons.build_outlined,
      activeIcon: Icons.build,
      label: 'Servis',
      route: 'services',
    ),
    SidebarItem(
      icon: Icons.history_outlined,
      activeIcon: Icons.history,
      label: 'Riwayat',
      route: 'history',
    ),
    SidebarItem(
      icon: Icons.backup_outlined,
      activeIcon: Icons.backup,
      label: 'Backup',
      route: 'backup',
    ),
    SidebarItem(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings,
      label: 'Pengaturan',
      route: 'settings',
    ),
  ];

  static const List<String> _pageTitles = [
    'Dashboard',
    'Daftar Kendaraan',
    'Servis',
    'Riwayat Servis',
    'Backup & Restore',
    'Pengaturan',
  ];

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () {},
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Row(
            children: [
              _Sidebar(
                items: _items,
                selectedIndex: _selectedIndex,
                onItemSelected: _setSelectedIndex,
              ),
              Expanded(
                child: Column(
                  children: [
                    _TopAppBar(
                      title: _pageTitles[_selectedIndex],
                      onSearch: (query) {
                        _openVehicleSearch(query: query);
                      },
                    ),
                    Expanded(
                      child: _buildPageContent(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageContent() {
    switch (_selectedIndex) {
      case 0:
        return DashboardScreen(
          onAddVehicle: _openAddVehicle,
          onAddService: _openAddService,
          onSearchVehicle: _openVehicleSearch,
          onBackupDatabase: _triggerBackup,
          onViewAllHistory: _openHistory,
        );
      case 1:
        return const VehicleScreen();
      case 2:
        return const ServiceListScreen();
      case 3:
        return const HistoryScreen();
      case 4:
        return const BackupScreen();
      case 5:
        return const SettingsScreen();
      default:
        return _PlaceholderPage(
          title: _pageTitles[_selectedIndex],
          icon: _items[_selectedIndex].activeIcon,
        );
    }
  }

  void _setSelectedIndex(int index) {
    if (_selectedIndex == index) {
      return;
    }
    setState(() => _selectedIndex = index);
  }

  void _openAddVehicle() {
    _setSelectedIndex(1);
    context.read<VehicleProvider>().clearSelection();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      AddEditVehicleDialog.show(context);
    });
  }

  void _openAddService() {
    _setSelectedIndex(2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      AddEditServiceDialog.show(context);
    });
  }

  void _openVehicleSearch({String query = ''}) {
    _setSelectedIndex(1);
    final provider = context.read<VehicleProvider>();
    provider.clearSelection();
    provider.setSearchQuery(query);
  }

  Future<void> _triggerBackup() async {
    _setSelectedIndex(4);
    final provider = context.read<BackupProvider>();
    provider.clearMessages();
    await provider.createBackup();
  }

  void _openHistory() {
    _setSelectedIndex(3);
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.items,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  final List<SidebarItem> items;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppConstants.sidebarWidth,
      decoration: const BoxDecoration(
        color: AppColors.sidebarBackground,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 8,
            offset: Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildHeader(),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: items.length,
              itemBuilder: (context, index) {
                return _SidebarNavItem(
                  item: items[index],
                  isSelected: index == selectedIndex,
                  onTap: () => onItemSelected(index),
                );
              },
            ),
          ),
          _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: AppConstants.topAppBarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.build_circle,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Workshop',
                  style: AppTypography.label.copyWith(
                    color: AppColors.sidebarTextActive,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Management',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.sidebarText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Text(
        'v${AppConstants.appVersion}',
        style: AppTypography.caption.copyWith(
          color: AppColors.sidebarText.withAlpha(128),
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final SidebarItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: widget.isSelected
                  ? AppColors.sidebarItemActive
                  : _isHovered
                      ? AppColors.sidebarItemHover
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  widget.isSelected ? widget.item.activeIcon : widget.item.icon,
                  size: 20,
                  color: widget.isSelected
                      ? AppColors.sidebarTextActive
                      : AppColors.sidebarText,
                ),
                const SizedBox(width: 12),
                Text(
                  widget.item.label,
                  style: AppTypography.bodyMedium.copyWith(
                    color: widget.isSelected
                        ? AppColors.sidebarTextActive
                        : AppColors.sidebarText,
                    fontWeight: widget.isSelected
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopAppBar extends StatelessWidget {
  const _TopAppBar({
    required this.title,
    required this.onSearch,
  });

  final String title;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppConstants.topAppBarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.divider),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
          SearchField(
            onChanged: onSearch,
          ),
        ],
      ),
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 64,
              color: AppColors.primary.withAlpha(60),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.textHint,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Halaman ini akan diimplementasi pada milestone berikutnya.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
