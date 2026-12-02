
import { useAuth } from "../auth/AuthContext";

interface DashboardPageProps {
  onAbrirProfissionais: () => void;
  onAbrirSolicitacoes: () => void;
  onAbrirAvaliacoes: () => void;
}

export default function DashboardPage({
  onAbrirProfissionais,
  onAbrirSolicitacoes,
  onAbrirAvaliacoes,
}: DashboardPageProps) {
  const { usuario, logout } = useAuth();

  return (
    <div className="dashboard-layout">
      <aside className="sidebar">
        <div className="sidebar-brand">
          <div className="brand-mark small">C</div>
          <span>ConectaObra</span>
        </div>

        <div className="sidebar-label">ADMINISTRAÇÃO</div>

        <nav className="sidebar-nav">
          <button
            className="nav-item active"
            type="button"
            aria-current="page"
          >
            <span>▦</span>
            Visão geral
          </button>

          <button
            className="nav-item"
            type="button"
            onClick={onAbrirProfissionais}
          >
            <span>♙</span>
            Profissionais
            <small>Gerenciar</small>
          </button>

          <button
            className="nav-item"
            type="button"
            onClick={onAbrirSolicitacoes}
          >
            <span>▤</span>
            Solicitações
            <small>Gerenciar</small>
          </button>

          <button
            className="nav-item"
            type="button"
            onClick={onAbrirAvaliacoes}
          >
            <span>☆</span>
            Avaliações
            <small>Gerenciar</small>
          </button>
        </nav>

        <div className="sidebar-bottom">
          <div className="admin-avatar">
            {(usuario?.email ?? "A").charAt(0).toUpperCase()}
          </div>

          <div className="admin-info">
            <strong>Administrador</strong>
            <span>{usuario?.email}</span>
          </div>

          <button
            className="logout-button"
            onClick={logout}
            title="Sair"
            aria-label="Sair do painel"
            type="button"
          >
            ↪
          </button>
        </div>
      </aside>

      <main className="dashboard-main">
        <header className="dashboard-header">
          <div>
            <span className="eyebrow">PAINEL ADMINISTRATIVO</span>
            <h1>Visão geral</h1>
          </div>

          <div className="header-user">
            <span className="status-dot" />
            Sessão administrativa ativa
          </div>
        </header>

        <section className="welcome-section">
          <div>
            <span className="welcome-tag">CONECTAOBRA</span>
            <h2>Olá, administrador!</h2>
            <p>
              Bem-vindo ao centro de gerenciamento da plataforma.
              Aqui você poderá acompanhar e administrar as atividades
              do ConectaObra.
            </p>
          </div>

          <div className="welcome-icon">⌂</div>
        </section>

        <section className="dashboard-section">
          <div className="section-heading">
            <h2>Gestão da plataforma</h2>
            <p>Escolha uma área para administrar.</p>
          </div>

          <div className="dashboard-grid">
            <article
              className="dashboard-card"
              onClick={onAbrirProfissionais}
              role="button"
              tabIndex={0}
              onKeyDown={(event) => {
                if (event.key === "Enter" || event.key === " ") {
                  event.preventDefault();
                  onAbrirProfissionais();
                }
              }}
            >
              <div className="dashboard-card-icon blue">♙</div>
              <h3>Profissionais</h3>
              <p>
                Analise cadastros, aprove novos profissionais
                e gerencie situações dos perfis.
              </p>
              <span className="card-status">
                Acessar gerenciamento
              </span>
            </article>

            <article
              className="dashboard-card"
              onClick={onAbrirSolicitacoes}
              role="button"
              tabIndex={0}
              onKeyDown={(event) => {
                if (event.key === "Enter" || event.key === " ") {
                  event.preventDefault();
                  onAbrirSolicitacoes();
                }
              }}
            >
              <div className="dashboard-card-icon green">▤</div>
              <h3>Solicitações</h3>
              <p>
                Acompanhe os pedidos de serviço, consulte os participantes
                e visualize o histórico de andamento.
              </p>
              <span className="card-status">
                Acessar gerenciamento
              </span>
            </article>

            <article
              className="dashboard-card"
              onClick={onAbrirAvaliacoes}
              role="button"
              tabIndex={0}
              onKeyDown={(event) => {
                if (event.key === "Enter" || event.key === " ") {
                  event.preventDefault();
                  onAbrirAvaliacoes();
                }
              }}
            >
              <div className="dashboard-card-icon amber">☆</div>
              <h3>Avaliações</h3>
              <p>
                Consulte notas, comentários e reputação
                dos profissionais cadastrados. Gerencie a visibilidade
                e consulte o histórico de moderação.
              </p>
              <span className="card-status">
                Acessar gerenciamento
              </span>
            </article>

            <article className="dashboard-card">
              <div className="dashboard-card-icon violet">▥</div>
              <h3>Relatórios</h3>
              <p>
                Acompanhe indicadores e dados gerais
                do ConectaObra.
              </p>
              <span className="card-status">Planejado</span>
            </article>
          </div>
        </section>

        <footer className="dashboard-footer">
          ConectaObra · Painel administrativo
        </footer>
      </main>
    </div>
  );
}
