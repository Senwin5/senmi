// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:senmi/services/driver_api_service.dart';
import 'package:senmi/senmi_package_screens/package_features/customer/customer_home_bottom/customer_bottomnav.dart';
import 'package:senmi/senmi_ride_screen/ride_features/customers/customer_home/passenger_bottom_nav.dart';
import 'package:senmi/senmi_ride_screen/ride_features/customers/customer_map_tracking/customer_ride_tracking_screen.dart';

const Color senmiPurple = Color(0xFF581C87);
const Color senmiLightPurple = Color(0xFF7C3AED);

class MainCustomerHome extends StatefulWidget {
  const MainCustomerHome({super.key});

  @override
  State<MainCustomerHome> createState() => _MainCustomerHomeState();
}

class _MainCustomerHomeState extends State<MainCustomerHome> {
  bool checkingActiveRide = true;
  bool _openedActiveRide = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkActiveRide();
    });
  }

  // ============================================================
  // CHECK FOR ACTIVE RIDE
  // ============================================================

  Future<void> _checkActiveRide() async {
    try {
      final activeRides = await RideService.getActiveRides();

      if (!mounted) return;

      if (activeRides.isEmpty) {
        setState(() {
          checkingActiveRide = false;
        });
        return;
      }

      if (_openedActiveRide) {
        return;
      }

      final firstRide = activeRides.first;

      if (firstRide is! Map) {
        setState(() {
          checkingActiveRide = false;
        });
        return;
      }

      final ride = Map<String, dynamic>.from(firstRide);

      final rideId = ride["ride_id"]?.toString();

      if (rideId == null || rideId.isEmpty || rideId == "null") {
        setState(() {
          checkingActiveRide = false;
        });
        return;
      }

      _openedActiveRide = true;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              RideTrackingScreen(rideId: rideId, onRideEnded: () {}),
        ),
      );

      if (!mounted) return;

      setState(() {
        checkingActiveRide = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        checkingActiveRide = false;
      });
    }
  }

  // ============================================================
  // NORMAL CUSTOMER HOME
  // ============================================================

  Widget _buildHome(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final backgroundColor = theme.scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ==================================================
              // TOP BRAND / HERO
              // ==================================================

              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 25),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? const [
                            Color(0xFF321348),
                            Color(0xFF21102D),
                            Color(0xFF160C1E),
                          ]
                        : const [
                            Color(0xFF581C87),
                            Color(0xFF6D28D9),
                            Color(0xFF7C3AED),
                          ],
                  ),
                  border: Border.all(
                    color: Colors.white.withOpacity(isDark ? 0.08 : 0.10),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: senmiPurple.withOpacity(isDark ? 0.22 : 0.18),
                      blurRadius: 28,
                      spreadRadius: -4,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // BRAND
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.15),
                            ),
                          ),
                          child: const Icon(
                            Icons.navigation_rounded,
                            color: Colors.white,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          "Senmi",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    // HERO TITLE
                    const Text(
                      "Move what matters.",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 29,
                        height: 1.08,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                      ),
                    ),

                    const SizedBox(height: 10),

                    // HERO SUBTITLE
                    Text(
                      "Choose a Senmi service to get started.",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.76),
                        fontSize: 14,
                        height: 1.55,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 29),

              // ==================================================
              // SECTION TITLE
              // ==================================================
              Text(
                "What would you like to do.",
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: isDark
                      ? Colors.white.withOpacity(0.50)
                      : Colors.black.withOpacity(0.52),
                ),
              ),

              const SizedBox(height: 18),

              // ==================================================
              // SERVICES
              // RIDE FIRST - PACKAGE SECOND
              // ==================================================
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // RIDE
                  Expanded(
                    child: _ServiceCard(
                      image: "assets/mainhome/senmi_ride.png",
                      title: "Book a Ride",
                      description: "Get where you need to go.",
                      iconColor: senmiPurple,
                      isPrimary: true,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RideCustomerBottomNav(),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(width: 14),

                  // PACKAGE DELIVERY
                  Expanded(
                    child: _ServiceCard(
                      image: "assets/mainhome/senmi_package.png",
                      title: "Send a Package",
                      description: "Send packages safely across Lagos.",
                      iconColor: senmiPurple,
                      isPrimary: false,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                const CustomerBottomNav(initialIndex: 0),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 80),

              // ==================================================
              // PROFESSIONAL SENMI JOURNEY ANIMATION
              // ==================================================
              const _BottomMovingAnimation(),

              const SizedBox(height: 14),

              // ==================================================
              // FOOTER
              // ==================================================
              Center(
                child: Text(
                  "Senmi • Move what matters.",
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.15,
                    color: isDark
                        ? Colors.white.withOpacity(0.30)
                        : Colors.black.withOpacity(0.34),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (checkingActiveRide) {
      final isDark = Theme.of(context).brightness == Brightness.dark;

      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.045)
                      : senmiPurple.withOpacity(0.055),
                  shape: BoxShape.circle,
                  border: Border.all(color: senmiPurple.withOpacity(0.12)),
                ),
                padding: const EdgeInsets.all(17),
                child: const CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: senmiPurple,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                "Getting things ready...",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? Colors.white.withOpacity(0.48)
                      : Colors.black.withOpacity(0.50),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _buildHome(context);
  }
}

// ============================================================
// PROFESSIONAL SENMI JOURNEY ANIMATION
// ============================================================

class _BottomMovingAnimation extends StatefulWidget {
  const _BottomMovingAnimation();

  @override
  State<_BottomMovingAnimation> createState() => _BottomMovingAnimationState();
}

class _BottomMovingAnimationState extends State<_BottomMovingAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 75,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromARGB(255, 60, 24, 101),
            Color.fromARGB(255, 105, 48, 149),
            Color.fromARGB(255, 91, 36, 163),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: senmiPurple.withOpacity(0.20),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progress = _controller.value;

          return LayoutBuilder(
            builder: (context, constraints) {
              final carWidth = 65.0;
              final leftPadding = 43.0;
              final rightPadding = 43.0;

              final travelDistance =
                  constraints.maxWidth - carWidth - leftPadding - rightPadding;

              final carLeft = leftPadding + (travelDistance * progress);

              return Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  // BACKGROUND GLOW
                  Positioned(
                    right: -40,
                    top: -65,
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.045),
                      ),
                    ),
                  ),

                  Positioned(
                    left: -50,
                    bottom: 5,
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFA855F7).withOpacity(0.09),
                      ),
                    ),
                  ),

                  // CITY SKYLINE
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 29,
                    child: CustomPaint(
                      size: const Size(double.infinity, 75),
                      painter: _SenmiCityPainter(),
                    ),
                  ),

                  // ROUTE LINE
                  Positioned(
                    left: 32,
                    right: 32,
                    bottom: 43,
                    child: CustomPaint(
                      size: const Size(double.infinity, 35),
                      painter: _SenmiRoutePainter(progress),
                    ),
                  ),

                  // PICKUP PIN
                  const Positioned(
                    left: 25,
                    bottom: 40,
                    child: _JourneyPin(icon: Icons.my_location_rounded),
                  ),

                  // DESTINATION PIN
                  const Positioned(
                    right: 25,
                    bottom: 40,
                    child: _JourneyPin(icon: Icons.location_on_rounded),
                  ),

                  // MOVING CAR
                  Positioned(
                    left: carLeft,
                    bottom: 16,
                    child: const _SenmiCar(),
                  ),

                  // ROAD
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 25,
                      color: const Color(0xFF170A28).withOpacity(0.70),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(
                            8,
                            (index) => Container(
                              width: 22,
                              height: 2,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.35),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

// ============================================================
// JOURNEY LOCATION PIN
// ============================================================

class _JourneyPin extends StatelessWidget {
  final IconData icon;

  const _JourneyPin({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 25,
      height: 25,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.20),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(icon, size: 14, color: senmiPurple),
    );
  }
}

// ============================================================
// SENMI CAR
// ============================================================

class _SenmiCar extends StatelessWidget {
  const _SenmiCar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 65,
      height: 42,
      child: Stack(
        children: [
          // CAR SHADOW
          Positioned(
            left: 5,
            right: 3,
            bottom: 3,
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.25),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),

          // CAR BODY
          Positioned(
            left: 2,
            right: 2,
            bottom: 8,
            child: Container(
              height: 19,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.white, Color(0xFFE8DDF5)],
                ),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Colors.white, width: 1),
              ),
            ),
          ),

          // CAR ROOF
          Positioned(
            left: 15,
            right: 13,
            bottom: 24,
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: const Color(0xFFBCA5D7),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(10),
                ),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
            ),
          ),

          // FRONT WINDOW
          Positioned(
            right: 15,
            bottom: 26,
            child: Container(
              width: 11,
              height: 8,
              decoration: BoxDecoration(
                color: const Color(0xFF43235F),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // REAR WINDOW
          Positioned(
            left: 18,
            bottom: 26,
            child: Container(
              width: 10,
              height: 8,
              decoration: BoxDecoration(
                color: const Color(0xFF43235F),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // FRONT LIGHT
          Positioned(
            right: 2,
            bottom: 15,
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFFFD98A),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // REAR LIGHT
          Positioned(
            left: 2,
            bottom: 15,
            child: Container(
              width: 4,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFFCA5A5),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // WHEELS
          const Positioned(left: 11, bottom: 3, child: _CarWheel()),

          const Positioned(right: 11, bottom: 3, child: _CarWheel()),
        ],
      ),
    );
  }
}

// ============================================================
// CAR WHEEL
// ============================================================

class _CarWheel extends StatelessWidget {
  const _CarWheel();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: const Color(0xFF17121D),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFB8A7C8), width: 2),
      ),
    );
  }
}

// ============================================================
// CITY SKYLINE PAINTER
// ============================================================

class _SenmiCityPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final buildings = [
      Rect.fromLTWH(0, 35, 28, 40),
      Rect.fromLTWH(34, 18, 25, 57),
      Rect.fromLTWH(65, 30, 32, 45),
      Rect.fromLTWH(105, 8, 30, 67),
      Rect.fromLTWH(143, 27, 25, 48),
      Rect.fromLTWH(178, 15, 34, 60),
      Rect.fromLTWH(220, 32, 28, 43),
      Rect.fromLTWH(258, 10, 30, 65),
      Rect.fromLTWH(298, 25, 34, 50),
      Rect.fromLTWH(340, 15, 30, 60),
      Rect.fromLTWH(378, 34, 28, 41),
    ];

    final buildingPaint = Paint()..color = Colors.white.withOpacity(0.075);

    final windowPaint = Paint()..color = Colors.white.withOpacity(0.12);

    for (final building in buildings) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(building, const Radius.circular(3)),
        buildingPaint,
      );

      for (double x = building.left + 7; x < building.right - 4; x += 10) {
        for (double y = building.top + 8; y < building.bottom - 5; y += 12) {
          canvas.drawRect(Rect.fromLTWH(x, y, 3, 4), windowPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
// ANIMATED ROUTE PAINTER
// ============================================================

class _SenmiRoutePainter extends CustomPainter {
  final double progress;

  _SenmiRoutePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 20)
      ..cubicTo(size.width * 0.25, 0, size.width * 0.65, 35, size.width, 15);

    // FULL ROUTE
    final backgroundPaint = Paint()
      ..color = Colors.white.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, backgroundPaint);

    // ANIMATED ROUTE
    final pathMetrics = path.computeMetrics().toList();

    if (pathMetrics.isNotEmpty) {
      final metric = pathMetrics.first;

      final animatedLength = metric.length * progress;

      final animatedPath = metric.extractPath(0, animatedLength);

      final activePaint = Paint()
        ..color = const Color(0xFFD8B4FE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(animatedPath, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SenmiRoutePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

// ============================================================
// SERVICE CARD
// ============================================================

class _ServiceCard extends StatelessWidget {
  final String image;
  final String title;
  final String description;
  final Color iconColor;
  final bool isPrimary;
  final VoidCallback onTap;

  const _ServiceCard({
    required this.image,
    required this.title,
    required this.description,
    required this.iconColor,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = isDark ? const Color(0xFF18161D) : Colors.white;

    final borderColor = isDark
        ? Colors.white.withOpacity(0.075)
        : Colors.black.withOpacity(0.055);

    final secondaryText = isDark
        ? Colors.white.withOpacity(0.46)
        : Colors.black.withOpacity(0.50);

    final titleColor = isDark ? Colors.white : const Color(0xFF18181B);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(23),
        splashColor: senmiPurple.withOpacity(0.09),
        highlightColor: senmiPurple.withOpacity(0.035),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(15, 15, 14, 14),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.24 : 0.055),
                blurRadius: 24,
                spreadRadius: -5,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // IMAGE
              Container(
                width: double.infinity,
                height: 108,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      iconColor.withOpacity(isDark ? 0.20 : 0.15),
                      iconColor.withOpacity(isDark ? 0.055 : 0.045),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: iconColor.withOpacity(0.075)),
                  boxShadow: [
                    BoxShadow(
                      color: iconColor.withOpacity(isDark ? 0.10 : 0.06),
                      blurRadius: 12,
                      spreadRadius: -4,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    image,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.image_not_supported_outlined,
                        size: 25,
                        color: isDark ? senmiLightPurple : iconColor,
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 17),

              // TITLE
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                  color: titleColor,
                ),
              ),

              const SizedBox(height: 7),

              // DESCRIPTION
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.42,
                  fontWeight: FontWeight.w400,
                  color: secondaryText,
                ),
              ),

              const SizedBox(height: 14),

              // ACTION
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isPrimary ? "Start a ride" : "Get started",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.05,
                        color: isPrimary ? senmiLightPurple : Colors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
