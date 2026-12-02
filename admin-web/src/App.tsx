
import { useState } from "react";
import { AuthProvider, useAuth } from "./auth/AuthContext";
import LoginPage from "./pages/LoginPage";
import DashboardPage from "./pages/DashboardPage";
import ProfissionaisPage from "./pages/ProfissionaisPage";
import SolicitacoesPage from "./pages/SolicitacoesPage";
import AvaliacoesPage from "./pages/AvaliacoesPage";
import "./App.css";

type Pagina =
  | "dashboard"
  | "profissionais"
  | "solicitacoes"
  | "avaliacoes";

function AppContent() {
  const { usuario, token } = useAuth();
  const [pagina, setPagina] = useState<Pagina>("dashboard");

  if (usuario?.tipo !== "ADMIN" || !token) {
    return <LoginPage />;
  }

  if (pagina === "profissionais") {
    return (
      <ProfissionaisPage
        token={token}
        onVoltar={() => setPagina("dashboard")}
        onSolicitacoes={() => setPagina("solicitacoes")}
        onAvaliacoes={() => setPagina("avaliacoes")}
      />
    );
  }

  if (pagina === "solicitacoes") {
    return (
      <SolicitacoesPage
        token={token}
        onVoltar={() => setPagina("dashboard")}
        onProfissionais={() => setPagina("profissionais")}
        onAvaliacoes={() => setPagina("avaliacoes")}
      />
    );
  }

  if (pagina === "avaliacoes") {
    return (
      <AvaliacoesPage
        token={token}
        onVoltar={() => setPagina("dashboard")}
        onProfissionais={() => setPagina("profissionais")}
        onSolicitacoes={() => setPagina("solicitacoes")}
      />
    );
  }

  return (
    <DashboardPage
      onAbrirProfissionais={() => setPagina("profissionais")}
      onAbrirSolicitacoes={() => setPagina("solicitacoes")}
      onAbrirAvaliacoes={() => setPagina("avaliacoes")}
    />
  );
}

export default function App() {
  return (
    <AuthProvider>
      <AppContent />
    </AuthProvider>
  );
}
