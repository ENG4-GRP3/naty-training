export interface Business {
  id: string;
  name: string;
  cnpj: string;
  phone: string | null;
  address: string | null;
  email: string;
  cep: string;
  situation: "ativo" | "pendente" | "concluido" | "desativado";
  createdAt: string;
}