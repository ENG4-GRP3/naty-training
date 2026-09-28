import 'package:flutter/material.dart';

import '../../core/themes/task_colors.dart';

/// Recorta as extremidades horizontais no formato exato da fita (chevron apontando para a esquerda/ou direita como na imagem).
/// Na imagem: a fita aponta para a direita:
/// Lado esquerdo entra (chanfro / recorte para dentro) ou lado esquerdo ponta para fora?
/// Observando a imagem:
/// No lado ESQUERDO: tem uma ponta saindo para a esquerda (<\) ou entrando?
/// Olhando atentamente a fita verde:
/// Lado ESQUERDO: ponta para a esquerda (x=0 no meio, x=arrowDepth no topo e base)
/// Lado DIREITO: chanfro entrando (ponta interna ou cortada reta? Não, é recortada para dentro!)
class RibbonClipper extends CustomClipper<Path> {
  const RibbonClipper({this.arrowDepth = 12.0});

  final double arrowDepth;

  @override
  Path getClip(Size size) {
    final path = Path();
    // Lado esquerdo: chanfro recortado para dentro (>)
    path.moveTo(0, 0);
    path.lineTo(arrowDepth, size.height / 2);
    path.lineTo(0, size.height);
    // Linha inferior até a direita
    path.lineTo(size.width - arrowDepth, size.height);
    // Lado direito: ponta saliente para fora (>)
    path.lineTo(size.width, size.height / 2);
    path.lineTo(size.width - arrowDepth, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant RibbonClipper oldClipper) =>
      oldClipper.arrowDepth != arrowDepth;
}

/// Faixa de status com gradiente e formato estilizado de ribbon/seta.
class StatusRibbon extends StatelessWidget {
  const StatusRibbon({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    const clipper = RibbonClipper(arrowDepth: 14);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: CustomPaint(
        painter: const _RibbonShadowPainter(clipper),
        child: ClipPath(
          clipper: clipper,
          child: Container(
            width: double.infinity,
            height: 38,
            decoration: const BoxDecoration(
              gradient: TaskColors.statusGradient,
            ),
            alignment: Alignment.center,
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sombra projetada no formato da fita (ClipPath cortaria um BoxShadow).
class _RibbonShadowPainter extends CustomPainter {
  const _RibbonShadowPainter(this.clipper);

  final RibbonClipper clipper;

  @override
  void paint(Canvas canvas, Size size) {
    final shadowPaint = Paint()
      ..color = TaskColors.shadow
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        Shadow.convertRadiusToSigma(4),
      );
    canvas.drawPath(
      clipper.getClip(size).shift(const Offset(0, 4)),
      shadowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RibbonShadowPainter oldDelegate) =>
      oldDelegate.clipper.arrowDepth != clipper.arrowDepth;
}
