import 'package:flutter/material.dart';

class ResponsiveHelper {
  // Breakpoint constants
  static const double mobileMaxWidth = 600;
  static const double tabletMaxWidth = 1024;
  static const double desktopMaxWidth = 1440;
  
  // More granular breakpoints for better control
  static const double xsWidth = 360;    // Extra small phones
  static const double smWidth = 600;    // Small tablets/large phones
  static const double mdWidth = 1024;   // Medium screens/tablets
  static const double lgWidth = 1440;   // Large screens/desktops
  static const double xlWidth = 1920;   // Extra large screens
  
  static bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < mobileMaxWidth;
  }
  
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= mobileMaxWidth && width < tabletMaxWidth;
  }
  
  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= tabletMaxWidth;
  }
  
  // More specific breakpoint checks
  static bool isXS(BuildContext context) {
    return MediaQuery.of(context).size.width < xsWidth;
  }
  
  static bool isSM(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= xsWidth && width < smWidth;
  }
  
  static bool isMD(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= smWidth && width < mdWidth;
  }
  
  static bool isLG(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= mdWidth && width < lgWidth;
  }
  
  static bool isXL(BuildContext context) {
    return MediaQuery.of(context).size.width >= lgWidth;
  }
  
  // Dynamic screen size classification
  static ResponsiveScreenType getScreenType(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < xsWidth) return ResponsiveScreenType.extraSmall;
    if (width < smWidth) return ResponsiveScreenType.small;
    if (width < mdWidth) return ResponsiveScreenType.medium;
    if (width < lgWidth) return ResponsiveScreenType.large;
    return ResponsiveScreenType.extraLarge;
  }
  
  // Get responsive value based on screen size
  static T getResponsiveValue<T>(BuildContext context, {
    T? xs,
    T? sm,
    T? md,
    T? lg,
    T? xl,
    required T defaultValue,
  }) {
    final screenType = getScreenType(context);
    switch (screenType) {
      case ResponsiveScreenType.extraSmall:
        return xs ?? sm ?? md ?? lg ?? xl ?? defaultValue;
      case ResponsiveScreenType.small:
        return sm ?? xs ?? md ?? lg ?? xl ?? defaultValue;
      case ResponsiveScreenType.medium:
        return md ?? sm ?? lg ?? xs ?? xl ?? defaultValue;
      case ResponsiveScreenType.large:
        return lg ?? md ?? sm ?? xl ?? xs ?? defaultValue;
      case ResponsiveScreenType.extraLarge:
        return xl ?? lg ?? md ?? sm ?? xs ?? defaultValue;
    }
  }
  
  // Get responsive padding
  static EdgeInsets getResponsivePadding(BuildContext context, {
    double xs = 8.0,
    double sm = 12.0,
    double md = 16.0,
    double lg = 20.0,
    double xl = 24.0,
  }) {
    final padding = getResponsiveValue<double>(
      context,
      xs: xs,
      sm: sm,
      md: md,
      lg: lg,
      xl: xl,
      defaultValue: md,
    );
    return EdgeInsets.all(padding);
  }
  
  // Get responsive margin
  static EdgeInsets getResponsiveMargin(BuildContext context, {
    double xs = 4.0,
    double sm = 8.0,
    double md = 12.0,
    double lg = 16.0,
    double xl = 20.0,
  }) {
    final margin = getResponsiveValue<double>(
      context,
      xs: xs,
      sm: sm,
      md: md,
      lg: lg,
      xl: xl,
      defaultValue: md,
    );
    return EdgeInsets.all(margin);
  }
  
  // Get responsive font size
  static double getResponsiveFontSize(BuildContext context, {
    double xs = 12.0,
    double sm = 14.0,
    double md = 16.0,
    double lg = 18.0,
    double xl = 20.0,
  }) {
    return getResponsiveValue<double>(
      context,
      xs: xs,
      sm: sm,
      md: md,
      lg: lg,
      xl: xl,
      defaultValue: md,
    );
  }
  
  // Get responsive grid count
  static int getResponsiveGridCount(BuildContext context, {
    int xs = 1,
    int sm = 2,
    int md = 3,
    int lg = 4,
    int xl = 5,
  }) {
    return getResponsiveValue<int>(
      context,
      xs: xs,
      sm: sm,
      md: md,
      lg: lg,
      xl: xl,
      defaultValue: md,
    );
  }
  
  // Get sidebar width based on screen size
  static double getSidebarWidth(BuildContext context) {
    return getResponsiveValue<double>(
      context,
      xs: 0,        // Hidden on extra small
      sm: 0,        // Hidden on small  
      md: 200,      // Collapsed on medium
      lg: 230,      // Normal on large
      xl: 250,      // Expanded on extra large
      defaultValue: 230,
    );
  }
  
  // Check if sidebar should be shown as drawer
  static bool shouldUseDrawer(BuildContext context) {
    return getScreenType(context) == ResponsiveScreenType.extraSmall ||
           getScreenType(context) == ResponsiveScreenType.small;
  }
  
  // Get responsive dialog width
  static double getDialogWidth(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return getResponsiveValue<double>(
      context,
      xs: screenWidth * 0.95,
      sm: screenWidth * 0.9,
      md: screenWidth * 0.7,
      lg: screenWidth * 0.6,
      xl: screenWidth * 0.5,
      defaultValue: screenWidth * 0.8,
    );
  }
  
  // Get responsive dialog height
  static double getDialogMaxHeight(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    return getResponsiveValue<double>(
      context,
      xs: screenHeight * 0.8,
      sm: screenHeight * 0.85,
      md: screenHeight * 0.75,
      lg: screenHeight * 0.7,
      xl: screenHeight * 0.65,
      defaultValue: screenHeight * 0.8,
    );
  }
}

enum ResponsiveScreenType {
  extraSmall,  // < 360px
  small,       // 360px - 600px
  medium,      // 600px - 1024px
  large,       // 1024px - 1440px
  extraLarge,  // > 1440px
}

// Responsive widget that rebuilds based on screen size changes
class ResponsiveBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, ResponsiveScreenType screenType) builder;
  final Widget? mobile;
  final Widget? tablet;
  final Widget? desktop;
  
  const ResponsiveBuilder({
    super.key,
    required this.builder,
    this.mobile,
    this.tablet,
    this.desktop,
  });
  
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenType = ResponsiveHelper.getScreenType(context);
        
        // If specific widgets are provided for different screen types
        if (mobile != null && (screenType == ResponsiveScreenType.extraSmall || 
                              screenType == ResponsiveScreenType.small)) {
          return mobile!;
        }
        
        if (tablet != null && screenType == ResponsiveScreenType.medium) {
          return tablet!;
        }
        
        if (desktop != null && (screenType == ResponsiveScreenType.large || 
                               screenType == ResponsiveScreenType.extraLarge)) {
          return desktop!;
        }
        
        // Use builder function
        return builder(context, screenType);
      },
    );
  }
}

// Responsive Grid that adjusts column count based on screen size
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final int? xsCrossAxisCount;
  final int? smCrossAxisCount;
  final int? mdCrossAxisCount;
  final int? lgCrossAxisCount;
  final int? xlCrossAxisCount;
  final double childAspectRatio;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.xsCrossAxisCount,
    this.smCrossAxisCount,
    this.mdCrossAxisCount,
    this.lgCrossAxisCount,
    this.xlCrossAxisCount,
    this.childAspectRatio = 1.0,
    this.crossAxisSpacing = 0.0,
    this.mainAxisSpacing = 0.0,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
  });
  
  @override
  Widget build(BuildContext context) {
    final crossAxisCount = ResponsiveHelper.getResponsiveValue<int>(
      context,
      xs: xsCrossAxisCount,
      sm: smCrossAxisCount,
      md: mdCrossAxisCount,
      lg: lgCrossAxisCount,
      xl: xlCrossAxisCount,
      defaultValue: 2,
    );
    
    return GridView.builder(
      padding: padding,
      physics: physics,
      shrinkWrap: shrinkWrap,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: childAspectRatio,
        crossAxisSpacing: crossAxisSpacing,
        mainAxisSpacing: mainAxisSpacing,
      ),
      itemCount: children.length,
      itemBuilder: (context, index) => children[index],
    );
  }
}

// Responsive Wrap for button layouts
class ResponsiveWrap extends StatelessWidget {
  final List<Widget> children;
  final WrapAlignment alignment;
  final double spacing;
  final double runSpacing;
  final Axis direction;
  
  const ResponsiveWrap({
    super.key,
    required this.children,
    this.alignment = WrapAlignment.start,
    this.spacing = 8.0,
    this.runSpacing = 8.0,
    this.direction = Axis.horizontal,
  });
  
  @override
  Widget build(BuildContext context) {
    final responsiveSpacing = ResponsiveHelper.getResponsiveValue<double>(
      context,
      xs: spacing * 0.5,
      sm: spacing * 0.75,
      md: spacing,
      lg: spacing * 1.25,
      xl: spacing * 1.5,
      defaultValue: spacing,
    );
    
    return Wrap(
      alignment: alignment,
      spacing: responsiveSpacing,
      runSpacing: runSpacing,
      direction: direction,
      children: children,
    );
  }
}