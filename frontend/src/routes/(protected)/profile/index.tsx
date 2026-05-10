import { component$, useSignal, useVisibleTask$ } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { Navbar } from "../../../components/navbar/navbar";
import styles from "./profile.module.css";

// 1. INTERFACE: O molde exato que o Backend vai te devolver no futuro
interface User {
  id: string;
  name: string;
  email: string;
  cpf: string;
  phone: string | null;
  description: string | null;
  active: "ativo" | "pendente" | "desativado";
  createdAt: string;
}

// 2. MOCK: Dados temporários para você criar o visual da tela
const MOCK_USER: User = {
  id: "6969",
  name: "Vinycius elias",
  email: "usuario@teste.com.br",
  cpf: "12345678901",
  phone: "45999999999",
  description: "NatyDev",
  active: "ativo",
  createdAt: new Date().toISOString(),
};

// 3. UTILITÁRIOS (Formatações visuais)
export const formatCPFDisplay = (cpf?: string | null) => {
  if (!cpf) return "Não informado";
  const num = cpf.replace(/\D/g, "");
  return num.length === 11 ? num.replace(/(\d{3})(\d{3})(\d{3})(\d{2})/, "$1.$2.$3-$4") : cpf;
};

export const formatPhoneDisplay = (phone?: string | null) => {
  if (!phone) return "Não informado";
  const num = phone.replace(/\D/g, "");
  if (num.length === 11) return num.replace(/(\d{2})(\d{5})(\d{4})/, "($1) $2-$3");
  if (num.length === 10) return num.replace(/(\d{2})(\d{4})(\d{4})/, "($1) $2-$3");
  return phone;
};

const getInitials = (name: string) => name ? name.split(" ").slice(0, 2).map(n => n[0]).join("").toUpperCase() : "?";

// 4. COMPONENTE PRINCIPAL
export default component$(() => {
  const isNavbarCollapsed = useSignal(false);
  
  // Estados que espelham o comportamento de uma API real
  const profileUser = useSignal<User | null>(null);
  const isLoading = useSignal(true);

  // ====================================================================
  // INTEGRAÇÃO FUTURA COM BACKEND (Ponto de Manutenção)
  // ====================================================================
  useVisibleTask$(async () => {
    
    // 💡DESCOMENTE ESTE CÓDIGO:
    /*
    try {
      const token = localStorage.getItem("accessToken");
      const response = await fetch("http://localhost:8080/user/me", { // Coloque a rota certa aqui
        headers: { "Authorization": `Bearer ${token}` }
      });
      if (response.ok) {
        profileUser.value = await response.json();
      }
    } catch (error) {
      console.error("Erro ao buscar perfil:", error);
    } finally {
      isLoading.value = false;
    }
    */

    // ⛔ REMOVA ESTE BLOCO QUANDO O BACKEND FUNCIONAR:
    // Simula o tempo de resposta da internet (meio segundo) e carrega o mock
    setTimeout(() => {
      profileUser.value = MOCK_USER;
      isLoading.value = false;
    }, 500); 

  });
  // ====================================================================

  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>
      <Navbar
        isCollapsed={isNavbarCollapsed.value}
        onToggle$={() => (isNavbarCollapsed.value = !isNavbarCollapsed.value)}
      />

      <div class={styles.profileContainer}>
        {/* Lógica condicional: Carregando -> Sucesso -> Erro */}
        {isLoading.value ? (
          <div style={{ padding: '40px', textAlign: 'center' }}>Carregando seus dados...</div>
        ) : profileUser.value ? (
          <div class={styles.card}>
            
            {/* COLUNA ESQUERDA */}
            <div class={styles.leftColumn}>
              <div class={styles.avatar}>{getInitials(profileUser.value.name)}</div>
              
              <div class={styles.sectionTitle}>Cargo / Função</div>
              <div class={styles.workBlock}>
                <div class={styles.workTitle}>
                  {profileUser.value.description || "Usuário do Sistema"}
                  <span class={styles.badge}>Admin</span>
                </div>
                <div class={styles.workDesc}>CPF: {formatCPFDisplay(profileUser.value.cpf)}</div>
              </div>

              <div class={styles.sectionTitle} style={{marginTop: '20px'}}>Status da Conta</div>
              <div class={styles.workDesc} style={{ 
                textTransform: 'capitalize', 
                color: profileUser.value.active === 'ativo' ? '#27ae60' : '#e74c3c', 
                fontWeight: '600' 
              }}>
                ● {profileUser.value.active}
              </div>
            </div>

            {/* COLUNA DIREITA */}
            <div class={styles.rightColumn}>
              <div class={styles.header}>
                <div class={styles.nameRow}>
                  <h1 class={styles.name}>{profileUser.value.name}</h1>
                  <span class={styles.location}>📍 Brasil</span>
                </div>
                <p class={styles.role}>{profileUser.value.email}</p>
                
                <div class={styles.actions}>
                  <button class={styles.btnPrimary}>Editar Perfil</button>
                  <button class={styles.btnSecondary}>Configurações</button>
                </div>
              </div>

              <div class={styles.tabs}>
                <div class={`${styles.tab} ${styles.tabActive}`}>Visão Geral</div>
              </div>

              <div class={styles.sectionTitle}>Contatos</div>
              <div class={styles.infoGrid}>
                <div class={styles.infoRow}>
                  <span class={styles.infoLabel}>Telefone:</span>
                  <span class={styles.infoValue}>{formatPhoneDisplay(profileUser.value.phone)}</span>
                </div>
                <div class={styles.infoRow}>
                  <span class={styles.infoLabel}>E-mail:</span>
                  <span class={styles.infoValue}>{profileUser.value.email}</span>
                </div>
              </div>

              <div class={styles.sectionTitle} style={{marginTop: '30px'}}>Informações da Conta</div>
              <div class={styles.infoGrid}>
                <div class={styles.infoRow}>
                  <span class={styles.infoLabel}>ID da Conta:</span>
                  <span class={`${styles.infoValue} ${styles.infoValueDark}`}>#{profileUser.value.id.substring(0,8)}</span>
                </div>
                <div class={styles.infoRow}>
                  <span class={styles.infoLabel}>Data de Cadastro:</span>
                  <span class={`${styles.infoValue} ${styles.infoValueDark}`}>
                    {new Date(profileUser.value.createdAt).toLocaleDateString('pt-BR')}
                  </span>
                </div>
              </div>

            </div>
          </div>
        ) : (
          <div style={{ padding: '40px', textAlign: 'center', color: '#e74c3c' }}>
            Nenhum perfil encontrado.
          </div>
        )}
      </div>
    </div>
  );
});

export const head: DocumentHead = {
  title: "Meu Perfil",
};