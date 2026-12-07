import 'package:flutter/material.dart';
import '../../config/institution_config.dart';
import '../../design_system/orbit_colors.dart';
import '../debug/orbit_debug_switch_panel.dart';
import 'orbit_header.dart';
import 'orbit_sidebar.dart';

/// Responsive master application shell for ORBIT.
class OrbitShell extends StatefulWidget {
  const OrbitShell({
    super.key,
    required this.body,
    this.selectedRoute = 'home',
    this.onRouteSelected,
    this.onPersonaSelected,
    this.authenticated = false,
    this.onAccountSelected,
  });

  final Widget body;
  final String selectedRoute;
  final ValueChanged<String>? onRouteSelected;
  final ValueChanged<OrbitUserProfile>? onPersonaSelected;
  final bool authenticated;
  final VoidCallback? onAccountSelected;

  @override
  State<OrbitShell> createState() => _OrbitShellState();
}

class _OrbitShellState extends State<OrbitShell> {
  bool _isSidebarCollapsed = false;
  bool _userExplicitlyCollapsed = false;
  double _sidebarWidth = 268.0;

  void _toggleSidebar() {
    setState(() {
      _isSidebarCollapsed = !_isSidebarCollapsed;
      _userExplicitlyCollapsed = _isSidebarCollapsed;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;
        final isTablet =
            constraints.maxWidth >= 768 && constraints.maxWidth < 1100;

        final effectiveCollapsed =
            isTablet || (isMobile ? false : _userExplicitlyCollapsed);

        return Scaffold(
          backgroundColor: OrbitColors.background,
          drawer: isMobile
              ? Drawer(
                  child: OrbitSidebar(
                    key: ValueKey('sidebar_drawer_${InstitutionConfig.activeProfile.id}_${widget.selectedRoute}'),
                    selectedRoute: widget.selectedRoute,
                    onRouteSelected: (route) {
                      widget.onRouteSelected?.call(route);
                      Navigator.of(context).pop();
                    },
                    isCollapsed: false,
                  ),
                )
              : null,
          body: Row(
            children: [
              if (!isMobile) ...[
                OrbitSidebar(
                  key: ValueKey('sidebar_${InstitutionConfig.activeProfile.id}_${widget.selectedRoute}'),
                  selectedRoute: widget.selectedRoute,
                  onRouteSelected: (route) => widget.onRouteSelected?.call(route),
                  isCollapsed: effectiveCollapsed,
                  customWidth: _sidebarWidth,
                  onToggleCollapse: _toggleSidebar,
                ),
                if (!effectiveCollapsed)
                  MouseRegion(
                    cursor: SystemMouseCursors.resizeColumn,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onHorizontalDragUpdate: (details) {
                        setState(() {
                          _sidebarWidth = (_sidebarWidth + details.delta.dx).clamp(190.0, 420.0);
                        });
                      },
                      child: Container(
                        width: 6,
                        color: Colors.transparent,
                        alignment: Alignment.center,
                        child: Container(
                          width: 2,
                          color: const Color(0xFFCBD5E1),
                        ),
                      ),
                    ),
                  ),
              ],
              Expanded(
                child: Column(
                  children: [
                    OrbitHeader(
                      key: ValueKey('header_${InstitutionConfig.activeProfile.id}_${widget.selectedRoute}'),
                      onMenuToggle: isMobile
                          ? () => Scaffold.of(context).openDrawer()
                          : _toggleSidebar,
                      isSidebarCollapsed: effectiveCollapsed,
                      onNavigateToRoute: widget.onRouteSelected,
                      onAccountSelected: widget.onAccountSelected,
                      onPersonaSelected: (selectedProfile) {
                        debugPrint('[OrbitShell] Forwarding onPersonaSelected: targetId=${selectedProfile.id}');
                        widget.onPersonaSelected?.call(selectedProfile);
                      },
                    ),
                    Expanded(
                      child: KeyedSubtree(
                        key: ValueKey('workspace_subtree_${InstitutionConfig.activeProfile.id}_${widget.selectedRoute}'),
                        child: SelectionArea(
                          child: widget.body,
                        ),
                      ),
                    ),
                    if (!widget.authenticated) const OrbitDebugSwitchPanel(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
