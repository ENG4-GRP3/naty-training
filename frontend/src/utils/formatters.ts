/**
 * Utilitários de formatação reutilizáveis em qualquer tela.
 * Importe o que precisar: import { formatCNPJ, formatPhone } from "@/utils/formatters";
 */

/** Formata 14 dígitos → XX.XXX.XXX/XXXX-XX */
export const formatCNPJ = (cnpj: string | undefined | null): string => {
  if (!cnpj) return "";
  const n = cnpj.replace(/\D/g, "");
  if (n.length !== 14) return cnpj;
  return n.replace(/(\d{2})(\d{3})(\d{3})(\d{4})(\d{2})/, "$1.$2.$3/$4-$5");
};

/** Formata 10 ou 11 dígitos → (XX) XXXX-XXXX ou (XX) XXXXX-XXXX */
export const formatPhone = (phone: string | undefined | null): string => {
  if (!phone) return "";
  const n = phone.replace(/\D/g, "");
  if (n.length === 11) return n.replace(/(\d{2})(\d{5})(\d{4})/, "($1) $2-$3");
  if (n.length === 10) return n.replace(/(\d{2})(\d{4})(\d{4})/, "($1) $2-$3");
  return phone;
};