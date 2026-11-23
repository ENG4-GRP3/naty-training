import 'package:flutter/material.dart';

import '../../../domain/models/business_model.dart';
import '../../../utils/masks.dart';
import '../../core/themes/profile_colors.dart';
import '../../core/themes/task_colors.dart';
import 'business_style.dart';

/// A company in the Empresas list: what the web table shows in its columns
/// (EMPRESA, CNPJ, CEP, ENDEREÇO, Status), stacked for a phone.
///
/// Pass [onTap] to make it editable and [onDelete] to show the delete button;
/// both are left out for someone who may not manage companies.
class BusinessCard extends StatelessWidget {
  const BusinessCard({
    required this.business,
    this.onTap,
    this.onDelete,
    super.key,
  });

  final BusinessModel business;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final radius = BorderRadius.circular(16);
    final cep = business.cep;
    final address = business.address;

    return Material(
      color: colors.card,
      borderRadius: radius,
      elevation: 1,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: BusinessPalette.primary,
                child: Text(
                  business.name.trim().isEmpty
                      ? '?'
                      : business.name.trim()[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            business.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: colors.heading,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusPill(situation: business.situation),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _InfoLine(
                      icon: Icons.badge_outlined,
                      text: business.cnpj.isEmpty
                          ? 'CNPJ não informado'
                          : maskCnpj(business.cnpj),
                    ),
                    if (cep != null && cep.isNotEmpty)
                      _InfoLine(
                        icon: Icons.markunread_mailbox_outlined,
                        text: 'CEP ${maskCep(cep)}',
                      ),
                    if (address != null && address.isNotEmpty)
                      _InfoLine(
                        icon: Icons.location_on_outlined,
                        text: address,
                      ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Excluir empresa',
                  visualDensity: VisualDensity.compact,
                  color: BusinessPalette.red,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: onDelete,
                )
              else
                const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final muted = TaskColors.of(context).textMuted;
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 15, color: muted),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12.5, height: 1.3, color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.situation});

  final BusinessSituation situation;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: situation.color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        situation.label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}
