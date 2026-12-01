import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme.dart';

class GradientText extends StatelessWidget {
  final String text;
  final double size;
  const GradientText(this.text, {super.key, this.size = 28});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (r) => RunakstaTheme.brandGradient.createShader(r),
      child: Text(text, style: GoogleFonts.pacifico(fontSize: size, color: Colors.white)),
    );
  }
}

class Avatar extends StatelessWidget {
  final String? url;
  final double radius;
  const Avatar({super.key, this.url, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    final has = url != null && url!.isNotEmpty;
    return CircleAvatar(
      radius: radius,
      backgroundColor: RunakstaTheme.card,
      backgroundImage: has ? CachedNetworkImageProvider(url!) : null,
      child: has ? null : Icon(Icons.person, size: radius),
    );
  }
}

void showMsg(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}
