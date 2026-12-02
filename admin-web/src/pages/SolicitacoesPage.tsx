import { useEffect, useState } from "react";
import { useAuth } from "../auth/AuthContext";
import {
  listarSolicitacoesAdmin,
  obterDetalheSolicitacaoAdmin,
  listarHistoricoSolicitacaoAdmin,
  type FiltroSolicitacoes,
  type HistoricoSolicitacaoAdmin,
  type PaginaSolicitacoes,
  type SolicitacaoAdmin,
  type StatusSolicitacao,
} from "../services/adminSolicitacoes";
import "../App.css";
import "./SolicitacoesPage.css";

interface SolicitacoesPageProps {
  token: string;
  onVoltar: () => void;
  onProfissionais?: () => void;
  onAvaliacoes?: () => void;
}

const STATUS_OPTIONS: { value: StatusSolicitacao | ""; label: string }[] = [
  { value: "", label: "Todos os status" },
  { value: "PENDENTE", label: "Pendente" },
  { value: "ACEITA", label: "Aceita" },
  { value: "RECUSADA", label: "Recusada" },
  { value: "EM_NEGOCIACAO", label: "Em negociação" },
  { value: "EM_EXECUCAO", label: "Em execução" },
  { value: "AGUARDANDO_CONFIRMACAO", label: "Aguardando confirmação" },
  { value: "CONCLUIDA", label: "Concluída" },
  { value: "CANCELADA", label: "Cancelada" },
];

const STATUS_LABELS: Record<StatusSolicitacao, string> = {
  PENDENTE: "Pendente",
  ACEITA: "Aceita",
  RECUSADA: "Recusada",
  EM_NEGOCIACAO: "Em negociação",
  EM_EXECUCAO: "Em execução",
  AGUARDANDO_CONFIRMACAO: "Aguardando confirmação",
  CONCLUIDA: "Concluída",
  CANCELADA: "Cancelada",
};

function formatarData(data: string | null | undefined): string {
  if (!data) return "Não informada";
  const dataConvertida = new Date(data);
  if (Number.isNaN(dataConvertida.getTime())) return data;
  return dataConvertida.toLocaleString("pt-BR", {
    dateStyle: "short",
    timeStyle: "short",
  });
}

function obterClasseStatus(status: StatusSolicitacao): string {
  return `status-solicitacao status-${status.toLowerCase()}`;
}

export default function SolicitacoesPage({
  token,
  onVoltar,
  onProfissionais,
  onAvaliacoes,
}: SolicitacoesPageProps) {
  const { usuario, logout } = useAuth();

  const [paginaDados, setPaginaDados] = useState<PaginaSolicitacoes | null>(null);
  const [status, setStatus] = useState<StatusSolicitacao | "">("");
  const [pagina, setPagina] = useState(0);
  const [tentativa, setTentativa] = useState(0);
  const [carregando, setCarregando] = useState(true);
  const [erro, setErro] = useState("");

  const [solicitacaoSelecionada, setSolicitacaoSelecionada] =
    useState<SolicitacaoAdmin | null>(null);
  const [historico, setHistorico] = useState<HistoricoSolicitacaoAdmin[]>([]);
  const [carregandoDetalhes, setCarregandoDetalhes] = useState(false);
  const [erroDetalhes, setErroDetalhes] = useState("");

  useEffect(() => {
    let ativo = true;

    async function carregar() {
      setCarregando(true);
      setErro("");

      const filtro: FiltroSolicitacoes = {
        pagina,
        tamanho: 10,
        ...(status ? { status } : {}),
      };

      try {
        const dados = await listarSolicitacoesAdmin(token, filtro);
        if (ativo) setPaginaDados(dados);
      } catch (error) {
        if (ativo) {
          setErro(
            error instanceof Error
              ? error.message
              : "Não foi possível carregar as solicitações."
          );
        }
      } finally {
        if (ativo) setCarregando(false);
      }
    }

    void carregar();
    return () => {
      ativo = false;
    };
  }, [token, status, pagina, tentativa]);

  async function abrirDetalhes(item: SolicitacaoAdmin) {
    setSolicitacaoSelecionada(item);
    setHistorico([]);
    setErroDetalhes("");
    setCarregandoDetalhes(true);

    try {
      const [detalhe, registros] = await Promise.all([
        obterDetalheSolicitacaoAdmin(token, item.id),
        listarHistoricoSolicitacaoAdmin(token, item.id),
      ]);
      setSolicitacaoSelecionada(detalhe);
      setHistorico(registros);
    } catch (error) {
      setErroDetalhes(
        error instanceof Error
          ? error.message
          : "Não foi possível carregar os detalhes da solicitação."
      );
    } finally {
      setCarregandoDetalhes(false);
    }
  }

  function fecharDetalhes() {
    setSolicitacaoSelecionada(null);
    setHistorico([]);
    setErroDetalhes("");
  }

  const total = paginaDados?.totalElements ?? 0;
  const totalPaginas = paginaDados?.totalPages ?? 0;

  return (
    <div className="dashboard-layout">
      <aside className="sidebar">
        <div className="sidebar-brand">
          <div className="brand-mark small">C</div>
          <span>ConectaObra</span>
        </div>

        <div className="sidebar-label">ADMINISTRAÇÃO</div>

        <nav className="sidebar-nav">
          <button className="nav-item" onClick={onVoltar} type="button">
            <span>▦</span> Visão geral
          </button>
          <button
            className="nav-item"
            onClick={onProfissionais}
            disabled={!onProfissionais}
            type="button"
          >
            <span>♙</span> Profissionais
          </button>
          <button className="nav-item active" type="button" aria-current="page">
            <span>▤</span> Solicitações
          </button>
          <button
            className="nav-item"
            onClick={onAvaliacoes}
            disabled={!onAvaliacoes}
            type="button"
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
            <h1>Solicitações</h1>
          </div>
          <div className="header-user">
            <span className="status-dot" /> Sessão administrativa ativa
          </div>
        </header>

        <section className="solicitacoes-page">
          <div className="solicitacoes-header">
            <div>
              <span className="section-eyebrow">ADMINISTRAÇÃO</span>
              <h2>Gestão de solicitações</h2>
              <p>
                Acompanhe os pedidos de serviço, consulte os participantes e
                verifique o histórico de andamento.
              </p>
            </div>
            <button
              className="btn-secondary"
              onClick={() => setTentativa((valor) => valor + 1)}
              disabled={carregando}
              type="button"
            >
              Atualizar
            </button>
          </div>

          <div className="solicitacoes-resumo">
            <div>
              <span>{status ? `Solicitações: ${STATUS_LABELS[status]}` : "Total de solicitações"}</span>
              <strong>{carregando ? "..." : total}</strong>
            </div>
            <span className="solicitacoes-resumo-legenda">
              {carregando
                ? "Consultando registros..."
                : total === 1
                  ? "1 registro encontrado"
                  : `${total} registros encontrados`}
            </span>
          </div>

          <div className="solicitacoes-filtros">
            <label htmlFor="filtro-status-solicitacao">Filtrar por status</label>
            <select
              id="filtro-status-solicitacao"
              value={status}
              onChange={(event) => {
                setStatus(event.target.value as StatusSolicitacao | "");
                setPagina(0);
              }}
            >
              {STATUS_OPTIONS.map((opcao) => (
                <option key={opcao.value || "TODOS"} value={opcao.value}>
                  {opcao.label}
                </option>
              ))}
            </select>
            <span className="solicitacoes-pagina-info">
              {paginaDados && total > 0
                ? `Página ${paginaDados.number + 1} de ${Math.max(totalPaginas, 1)}`
                : ""}
            </span>
          </div>

          {carregando && (
            <div className="estado-profissionais">Carregando solicitações...</div>
          )}

          {!carregando && erro && (
            <div className="estado-profissionais estado-erro">
              <strong>Não foi possível carregar as solicitações.</strong>
              <p>{erro}</p>
              <button
                className="btn-primary"
                onClick={() => setTentativa((valor) => valor + 1)}
                type="button"
              >
                Tentar novamente
              </button>
            </div>
          )}

          {!carregando && !erro && (paginaDados?.content.length ?? 0) === 0 && (
            <div className="estado-profissionais">
              <strong>Nenhuma solicitação encontrada.</strong>
              <p>Quando novos pedidos forem registrados, eles aparecerão nesta área.</p>
            </div>
          )}

          {!carregando && !erro && (paginaDados?.content.length ?? 0) > 0 && (
            <div className="lista-solicitacoes">
              {paginaDados?.content.map((item) => (
                <article className="solicitacao-admin-card" key={item.id}>
                  <div className="solicitacao-admin-topo">
                    <div>
                      <span className="solicitacao-id">SOLICITAÇÃO #{item.id.slice(0, 8).toUpperCase()}</span>
                      <h3>{item.categoriaNome || "Serviço sem categoria"}</h3>
                    </div>
                    <span className={obterClasseStatus(item.status)}>
                      {STATUS_LABELS[item.status]}
                    </span>
                  </div>

                  <p className="solicitacao-descricao-resumo">{item.descricao}</p>

                  <div className="solicitacao-admin-detalhes">
                    <div>
                      <span>Cliente</span>
                      <strong>{item.clienteNome || "Não informado"}</strong>
                    </div>
                    <div>
                      <span>Profissional</span>
                      <strong>{item.profissionalNome || "Não informado"}</strong>
                    </div>
                    <div>
                      <span>Local do serviço</span>
                      <strong>{item.localServico || "Não informado"}</strong>
                    </div>
                    <div>
                      <span>Solicitada em</span>
                      <strong>{formatarData(item.criadaEm)}</strong>
                    </div>
                  </div>

                  <div className="solicitacao-admin-acoes">
                    <button
                      className="btn-historico"
                      type="button"
                      onClick={() => void abrirDetalhes(item)}
                    >
                      Ver detalhes e histórico
                    </button>
                  </div>
                </article>
              ))}
            </div>
          )}

          {!carregando && !erro && totalPaginas > 1 && (
            <div className="solicitacoes-paginacao">
              <button
                className="btn-secondary"
                type="button"
                onClick={() => setPagina((atual) => Math.max(0, atual - 1))}
                disabled={paginaDados?.first ?? true}
              >
                Anterior
              </button>
              <span>
                Página {(paginaDados?.number ?? pagina) + 1} de {totalPaginas}
              </span>
              <button
                className="btn-secondary"
                type="button"
                onClick={() => setPagina((atual) => atual + 1)}
                disabled={paginaDados?.last ?? true}
              >
                Próxima
              </button>
            </div>
          )}

          {solicitacaoSelecionada && (
            <div className="modal-overlay">
              <div
                className="modal-conteudo modal-solicitacao-detalhe"
                role="dialog"
                aria-modal="true"
                aria-labelledby="titulo-detalhe-solicitacao"
              >
                <div className="modal-solicitacao-cabecalho">
                  <div>
                    <span className="section-eyebrow">CONSULTA ADMINISTRATIVA</span>
                    <h2 id="titulo-detalhe-solicitacao">Detalhes da solicitação</h2>
                    <p>{solicitacaoSelecionada.id}</p>
                  </div>
                  <button
                    className="fechar-modal"
                    type="button"
                    onClick={fecharDetalhes}
                    aria-label="Fechar detalhes"
                  >
                    ×
                  </button>
                </div>

                {carregandoDetalhes && (
                  <div className="estado-profissionais">Carregando detalhes e histórico...</div>
                )}

                {!carregandoDetalhes && erroDetalhes && (
                  <div className="mensagem-erro" role="alert">{erroDetalhes}</div>
                )}

                {!carregandoDetalhes && !erroDetalhes && (
                  <>
                    <div className="detalhe-solicitacao-status">
                      <span>Status atual</span>
                      <span className={obterClasseStatus(solicitacaoSelecionada.status)}>
                        {STATUS_LABELS[solicitacaoSelecionada.status]}
                      </span>
                    </div>

                    <div className="detalhe-solicitacao-grade">
                      <div>
                        <span>Categoria</span>
                        <strong>{solicitacaoSelecionada.categoriaNome}</strong>
                      </div>
                      <div>
                        <span>Cliente</span>
                        <strong>{solicitacaoSelecionada.clienteNome}</strong>
                      </div>
                      <div>
                        <span>Profissional</span>
                        <strong>{solicitacaoSelecionada.profissionalNome}</strong>
                      </div>
                      <div>
                        <span>Local do serviço</span>
                        <strong>{solicitacaoSelecionada.localServico}</strong>
                      </div>
                      <div>
                        <span>Criada em</span>
                        <strong>{formatarData(solicitacaoSelecionada.criadaEm)}</strong>
                      </div>
                      <div>
                        <span>Última atualização</span>
                        <strong>{formatarData(solicitacaoSelecionada.atualizadaEm)}</strong>
                      </div>
                    </div>

                    <div className="detalhe-solicitacao-descricao">
                      <span>Descrição do serviço</span>
                      <p>{solicitacaoSelecionada.descricao}</p>
                    </div>

                    <div className="historico-solicitacao-bloco">
                      <h3>Histórico de andamento</h3>
                      {historico.length === 0 ? (
                        <div className="estado-profissionais">
                          Nenhuma alteração registrada para esta solicitação.
                        </div>
                      ) : (
                        <div className="lista-historico-solicitacao">
                          {historico.map((registro) => (
                            <article className="historico-solicitacao-item" key={registro.id}>
                              <div className="historico-solicitacao-topo">
                                <div className="historico-solicitacao-transicao">
                                  <span>{registro.statusAnterior || "Criação"}</span>
                                  <span aria-hidden="true">→</span>
                                  <strong>{registro.statusNovo}</strong>
                                </div>
                                <time>{formatarData(registro.criadoEm)}</time>
                              </div>
                              <div className="historico-solicitacao-detalhes">
                                <span>Responsável: {registro.atorNome || "Não informado"}</span>
                                <p>{registro.motivo || "Sem observação registrada."}</p>
                              </div>
                            </article>
                          ))}
                        </div>
                      )}
                    </div>
                  </>
                )}

                <div className="modal-acoes">
                  <button className="btn-secondary" type="button" onClick={fecharDetalhes}>
                    Fechar
                  </button>
                </div>
              </div>
            </div>
          )}
        </section>

        <footer className="dashboard-footer">
          ConectaObra · Painel administrativo
        </footer>
      </main>
    </div>
  );
}
