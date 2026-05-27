import { component$, useSignal, useVisibleTask$, type PropFunction, $ } from "@builder.io/qwik";

const API_URL = "http://localhost:8080";

interface Business {
  id: string;
  name: string;
  cnpj: string;
}

export interface CompanySelectModalProps {
  isOpen: boolean;
  onClose$: PropFunction<() => void>;
  onSelect$: PropFunction<(companyId: string, companyName: string) => void>;
}

export default component$<CompanySelectModalProps>(({ isOpen, onClose$, onSelect$ }) => {
  const companies = useSignal<Business[]>([]);
  const isLoading = useSignal(false);
  const search = useSignal("");
  const selectedCompanyId = useSignal<string>("");

  useVisibleTask$(async ({ track }) => {
    track(() => isOpen);
    if (!isOpen) return;

    isLoading.value = true;
    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
      const response = await fetch(`${API_URL}/business`, {
        headers: {
          "Content-Type": "application/json",
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
      });
      if (response.ok) {
        companies.value = await response.json();
      }
    } catch (e) {
      console.error("Erro ao buscar empresas", e);
    } finally {
      isLoading.value = false;
    }
  });

  const handleConfirm = $(() => {
    const company = companies.value.find((c) => c.id === selectedCompanyId.value);
    if (company) {
      onSelect$(company.id, company.name);
    }
  });

  if (!isOpen) return null;

  const filteredCompanies = companies.value.filter(c => 
    c.name.toLowerCase().includes(search.value.toLowerCase()) || 
    c.cnpj.includes(search.value)
  );

  return (
    <div style={{ position: "fixed", top: 0, left: 0, right: 0, bottom: 0, backgroundColor: "rgba(0,0,0,0.5)", zIndex: 2000, display: "flex", justifyContent: "center", alignItems: "center",  }}>
      <div style={{ background: "white", borderRadius: "12px", width: "400px", maxWidth: "90%", display: "flex", flexDirection: "column", overflow: "hidden", boxShadow: "0 10px 25px rgba(0,0,0,0.2)" }}>
        <div style={{ padding: "16px", display: "flex", justifyContent: "space-between", alignItems: "center", background: "#6f5cf2", color: "white" }}>
          <h2 style={{ margin: 0, fontSize: "1.1rem", fontWeight: "600" }}>Selecionar Empresa</h2>
          <button onClick$={onClose$} style={{ background: "none", border: "none", color: "white", cursor: "pointer", fontSize: "1.2rem" }}>✕</button>
        </div>
        
        <div style={{ padding: "16px", display: "flex", flexDirection: "column", gap: "12px", maxHeight: "400px" }}>
          <input 
            type="text" 
            placeholder="Pesquisar empresa por nome ou CNPJ..." 
            bind:value={search}
            style={{ padding: "10px 12px", borderRadius: "8px", border: "1px solid #e2e8f0", width: "100%", boxSizing: "border-box", fontSize: "0.95rem", outline: "none", fontFamily: "inherit" }}
          />

          <div style={{ overflowY: "auto", flex: 1, border: "1px solid #e2e8f0", borderRadius: "8px" }}>
            {isLoading.value ? (
              <div style={{ padding: "20px", textAlign: "center", color: "#64748b" }}>Carregando empresas...</div>
            ) : filteredCompanies.length === 0 ? (
              <div style={{ padding: "20px", textAlign: "center", color: "#64748b" }}>Nenhuma empresa encontrada.</div>
            ) : (
              filteredCompanies.map(c => (
                <div
                  key={c.id}
                  onClick$={() => selectedCompanyId.value = c.id}
                  style={{
                    padding: "12px 16px",
                    borderBottom: "1px solid #f1f5f9",
                    cursor: "pointer",
                    background: selectedCompanyId.value === c.id ? "#705cf225" : "white",
                    transition: "background 0.2s"
                  }}
                >
                  <div style={{ color: "#1e293b", fontWeight: selectedCompanyId.value === c.id ? "600" : "500" }}>{c.name}</div>
                  <div style={{ fontSize: "0.8rem", color: "#64748b", marginTop: "4px" }}>CNPJ: {c.cnpj}</div>
                </div>
              ))
            )}
          </div>
        </div>

        <div style={{ padding: "16px", borderTop: "1px solid #e2e8f0", display: "flex", justifyContent: "flex-end", gap: "10px", background: "#f8fafc" }}>
          <button onClick$={onClose$} style={{ padding: "8px 16px", borderRadius: "6px", border: "1px solid #cbd5e1", background: "white", color: "#475569", cursor: "pointer", fontWeight: "500", fontFamily: "inherit" }}>Cancelar</button>
          <button onClick$={handleConfirm} disabled={!selectedCompanyId.value} style={{ padding: "8px 16px", borderRadius: "6px", border: "none", background: "#26c281", color: "white", cursor: selectedCompanyId.value ? "pointer" : "not-allowed", fontWeight: "500", fontFamily: "inherit", opacity: selectedCompanyId.value ? 1 : 0.6 }}>Confirmar Seleção</button>
        </div>
      </div>
    </div>
  );
});