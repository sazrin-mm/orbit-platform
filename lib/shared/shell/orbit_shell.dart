import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import 'orbit_header.dart';
import 'orbit_sidebar.dart';

/// Responsive master application shell for ORBIT.
class OrbitShell extends StatefulWidget {
  const OrbitShell({
    super.key,
    required this.body,
    this.selectedRoute = 'home',
    this.onRouteSelected,
  });

  final Widget body;
  final String selectedRoute;
  final ValueChanged<String>? onRouteSelected;

  @override
  State<OrbitShell> createState() => _OrbitShellState();
}

class _OrbitShellState extends State<OrbitShell> {
  bool _isSidebarCollapsed = false;
  bool _userExplicitlyCollapsed = false;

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
              if (!isMobile)
                OrbitSidebar(
                  selectedRoute: widget.selectedRoute,
                  onRouteSelected: (route) => widget.onRouteSelected?.call(route),
                  isCollapsed: effectiveCollapsed,
                  onToggleCollapse: _toggleSidebar,
                ),
              Expanded(
                child: Column(
                  children: [
                    OrbitHeader(
                      onMenuToggle: isMobile
                          ? () => Scaffold.of(context).openDrawer()
                          : _toggleSidebar,
                      isSidebarCollapsed: effectiveCollapsed,
                    ),
                    Expanded(
                      child: KeyedSubtree(
                        key: ValueKey(widget.selectedRoute),
                        child: SelectionArea(
                          child: widget.body,
                        ),
                      ),
                    ),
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
