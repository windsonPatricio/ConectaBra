
import { useEffect, useState, type FormEvent } from "react";
import { useAuth } from "../auth/AuthContext";
import {
  listarAvaliacoesAdmin,
  moderarAvaliacaoAdmin,
  listarHistoricoModeracaoAvaliacaoAdmin,
  type AvaliacaoAdmin,
  type PaginaAvaliacoesAdmin,
  type HistoricoModeracaoAvaliacaoAdmin,
} from "../services/adminAvaliacoes";
import "../App.css";
import "./AvaliacoesPage.css";

interface AvaliacoesPageProps {
  token: string;
  onVoltar: () => void;
  onProfissionais?: () => void;
  onSolicitacoes?: () => void;
}

type FiltroVisibilidade = "TODAS" | "VISIVEIS" | "OCULTAS";

function formatarData(data: string | null | undefined): string {
  if (!data) return "Não informada";

  const dataConvertida = new Date(data);

  if (Number.isNaN(dataConvertida.getTime())) return data;

  return dataConvertida.toLocaleString("pt-BR", {
    dateStyle: "short",
    timeStyle: "short",
  });
}

function formatarNota(nota: number): string {
  return `${Math.max(0, Math.min(5, nota)).toFixed(1).replace(".", ",")} / 5`;
}

export default function AvaliacoesPage({
  token,
  onVoltar,
  onProfissionais,
  onSolicitacoes,
}: AvaliacoesPageProps) {
  const { usuario, logout } = useAuth();

  const [paginaDados, setPaginaDados] =
    useState<PaginaAvaliacoesAdmin | null>(null);

  const [visibilidade, setVisibilidade] =
    useState<FiltroVisibilidade>("TODAS");

  const [pagina, setPagina] = useState(0);
  const [tentativa, setTentativa] = useState(0);
  const [carregando, setCarregando] = useState(true);
  const [erro, setErro] = useState("");

  const [moderacaoSelecionada, setModeracaoSelecionada] = useState<{
    avaliacao: AvaliacaoAdmin;
    visivel: boolean;
  } | null>(null);

  const [motivo, setMotivo] = useState("");
  const [salvandoModeracao, setSalvandoModeracao] = useState(false);
  const [erroModeracao, setErroModeracao] = useState("");

  const [historicoSelecionado, setHistoricoSelecionado] =
    useState<AvaliacaoAdmin | null>(null);

  const [historico, setHistorico] =
    useState<HistoricoModeracaoAvaliacaoAdmin[]>([]);

  const [carregandoHistorico, setCarregandoHistorico] = useState(false);
  const [erroHistorico, setErroHistorico] = useState("");

  useEffect(() => {
    let ativo = true;

    async function carregar() {
      setCarregando(true);
      setErro("");

      const filtro = {
        pagina,
        tamanho: 10,
        ...(visibilidade === "TODAS"
          ? {}
          : { visivel: visibilidade === "VISIVEIS" }),
      };

      try {
        const dados = await listarAvaliacoesAdmin(token, filtro);

        if (ativo) {
          setPaginaDados(dados);
        }
      } catch (error) {
        if (ativo) {
          setErro(
            error instanceof Error
              ? error.message
              : "Não foi possível carregar as avaliações."
          );
        }
      } finally {
        if (ativo) {
          setCarregando(false);
        }
      }
    }

    void carregar();

    return () => {
      ativo = false;
    };
  }, [token, visibilidade, pagina, tentativa]);

  function abrirModeracao(
    avaliacao: AvaliacaoAdmin,
    novaVisibilidade: boolean
  ) {
    setModeracaoSelecionada({
      avaliacao,
      visivel: novaVisibilidade,
    });
    setMotivo("");
    setErroModeracao("");
  }

  function fecharModeracao() {
    if (salvandoModeracao) return;

    setModeracaoSelecionada(null);
    setMotivo("");
    setErroModeracao("");
  }

  async function confirmarModeracao(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();

    if (!moderacaoSelecionada) return;

    const motivoLimpo = motivo.trim();

    if (!motivoLimpo) {
      setErroModeracao("Informe o motivo da moderação.");
      return;
    }

    if (motivoLimpo.length > 1000) {
      setErroModeracao("O motivo deve ter no máximo 1000 caracteres.");
      return;
    }

    setSalvandoModeracao(true);
    setErroModeracao("");

    try {
      await moderarAvaliacaoAdmin(
        token,
        moderacaoSelecionada.avaliacao.id,
        {
          visivel: moderacaoSelecionada.visivel,
          motivo: motivoLimpo,
        }
      );

      setModeracaoSelecionada(null);
      setMotivo("");
      setTentativa((valor) => valor + 1);
    } catch (error) {
      setErroModeracao(
        error instanceof Error
          ? error.message
          : "Não foi possível concluir a moderação."
      );
    } finally {
      setSalvandoModeracao(false);
    }
  }

  async function abrirHistorico(avaliacao: AvaliacaoAdmin) {
    setHistoricoSelecionado(avaliacao);
    setHistorico([]);
    setErroHistorico("");
    setCarregandoHistorico(true);

    try {
      const registros = await listarHistoricoModeracaoAvaliacaoAdmin(
        token,
        avaliacao.id
      );

      setHistorico(registros);
    } catch (error) {
      setErroHistorico(
        error instanceof Error
          ? error.message
          : "Não foi possível carregar o histórico."
      );
    } finally {
      setCarregandoHistorico(false);
    }
  }

  function fecharHistorico() {
    setHistoricoSelecionado(null);
    setHistorico([]);
    setErroHistorico("");
  }

  const total = paginaDados?.totalElements ?? 0;
  const totalPaginas = paginaDados?.totalPages ?? 0;

  const tituloFiltro =
    visibilidade === "VISIVEIS"
      ? "Avaliações visíveis"
      : visibilidade === "OCULTAS"
        ? "Avaliações ocultas"
        : "Total de avaliações";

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

          <button
            className="nav-item"
            onClick={onSolicitacoes}
            disabled={!onSolicitacoes}
            type="button"
          >
            <span>▤</span> Solicitações
          </button>

          <button
            className="nav-item active"
            type="button"
            aria-current="page"
          >
            <span>☆</span> Avaliações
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
            <h1>Avaliações</h1>
          </div>

          <div className="header-user">
            <span className="status-dot" />
            Sessão administrativa ativa
          </div>
        </header>

        <section className="avaliacoes-page">
          <div className="avaliacoes-header">
            <div>
              <span className="section-eyebrow">ADMINISTRAÇÃO</span>
              <h2>Gestão de avaliações</h2>
              <p>
                Consulte as avaliações recebidas pelos profissionais e
                gerencie sua visibilidade, mantendo o histórico de todas
                as ações administrativas.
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

          <div className="avaliacoes-resumo">
            <div>
              <span>{tituloFiltro}</span>
              <strong>{carregando ? "..." : total}</strong>
            </div>

            <span className="avaliacoes-resumo-legenda">
              {carregando
                ? "Consultando registros..."
                : total === 1
                  ? "1 registro encontrado"
                  : `${total} registros encontrados`}
            </span>
          </div>

          <div className="avaliacoes-filtros">
            <label htmlFor="filtro-visibilidade-avaliacao">
              Filtrar por visibilidade
            </label>

            <select
              id="filtro-visibilidade-avaliacao"
              value={visibilidade}
              onChange={(event) => {
                setVisibilidade(event.target.value as FiltroVisibilidade);
                setPagina(0);
              }}
            >
              <option value="TODAS">Todas as avaliações</option>
              <option value="VISIVEIS">Somente visíveis</option>
              <option value="OCULTAS">Somente ocultas</option>
            </select>

            <span className="avaliacoes-pagina-info">
              {paginaDados && total > 0
                ? `Página ${paginaDados.number + 1} de ${Math.max(
                    totalPaginas,
                    1
                  )}`
                : ""}
            </span>
          </div>

          {carregando && (
            <div className="estado-profissionais">
              Carregando avaliações...
            </div>
          )}

          {!carregando && erro && (
            <div className="estado-profissionais estado-erro">
              <strong>Não foi possível carregar as avaliações.</strong>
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
              <strong>Nenhuma avaliação encontrada.</strong>
              <p>
                Não existem avaliações para o filtro selecionado.
              </p>
            </div>
          )}

          {!carregando &&
            !erro &&
            (paginaDados?.content.length ?? 0) > 0 && (
              <div className="lista-avaliacoes">
                {paginaDados?.content.map((item) => (
                  <article className="avaliacao-admin-card" key={item.id}>
                    <div className="avaliacao-admin-topo">
                      <div>
                        <span className="avaliacao-id">
                          AVALIAÇÃO #{item.id.slice(0, 8).toUpperCase()}
                        </span>

                        <h3>{item.profissionalNome || "Profissional não informado"}</h3>

                        <span className="avaliacao-cliente">
                          Avaliação feita por{" "}
                          <strong>{item.clienteNome || "Cliente não informado"}</strong>
                        </span>
                      </div>

                      <span
                        className={`status-avaliacao ${
                          item.visivel ? "visivel" : "oculta"
                        }`}
                      >
                        {item.visivel ? "Visível" : "Oculta"}
                      </span>
                    </div>

                    <div className="avaliacao-nota">
                      <span
                        className="avaliacao-estrelas"
                        aria-label={`Nota ${item.nota} de 5`}
                      >
                        {"★".repeat(Math.max(0, Math.min(5, item.nota)))}
                        {"☆".repeat(Math.max(0, 5 - item.nota))}
                      </span>

                      <strong>{formatarNota(item.nota)}</strong>
                    </div>

                    <div className="avaliacao-admin-detalhes">
                      <div>
                        <span>Cliente</span>
                        <strong>{item.clienteNome || "Não informado"}</strong>
                      </div>

                      <div>
                        <span>Profissional</span>
                        <strong>{item.profissionalNome || "Não informado"}</strong>
                      </div>

                      <div>
                        <span>Solicitação</span>
                        <strong title={item.solicitacaoId}>
                          #{item.solicitacaoId.slice(0, 8).toUpperCase()}
                        </strong>
                      </div>

                      <div>
                        <span>Data da avaliação</span>
                        <strong>{formatarData(item.criadaEm)}</strong>
                      </div>
                    </div>

                    <div className="avaliacao-comentario">
                      <span>Comentário</span>
                      <p>
                        {item.comentario?.trim()
                          ? item.comentario
                          : "Esta avaliação não possui comentário escrito."}
                      </p>
                    </div>

                    <div className="avaliacao-admin-acoes">
                      <button
                        className="btn-historico"
                        type="button"
                        onClick={() => void abrirHistorico(item)}
                      >
                        Ver histórico
                      </button>

                      <button
                        className={
                          item.visivel
                            ? "btn-ocultar-avaliacao"
                            : "btn-restaurar-avaliacao"
                        }
                        type="button"
                        onClick={() =>
                          abrirModeracao(item, !item.visivel)
                        }
                      >
                        {item.visivel
                          ? "Ocultar avaliação"
                          : "Restaurar avaliação"}
                      </button>
                    </div>
                  </article>
                ))}
              </div>
            )}

          {!carregando && !erro && totalPaginas > 1 && (
            <div className="avaliacoes-paginacao">
              <button
                className="btn-secondary"
                type="button"
                onClick={() =>
                  setPagina((atual) => Math.max(0, atual - 1))
                }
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

          {moderacaoSelecionada && (
            <div className="modal-overlay">
              <form
                className="modal-conteudo modal-moderacao-avaliacao"
                role="dialog"
                aria-modal="true"
                aria-labelledby="titulo-modal-moderacao"
                onSubmit={(event) => void confirmarModeracao(event)}
              >
                <div className="modal-avaliacao-cabecalho">
                  <div>
                    <span className="section-eyebrow">
                      MODERAÇÃO ADMINISTRATIVA
                    </span>

                    <h2 id="titulo-modal-moderacao">
                      {moderacaoSelecionada.visivel
                        ? "Restaurar avaliação"
                        : "Ocultar avaliação"}
                    </h2>

                    <p>
                      Profissional:{" "}
                      {moderacaoSelecionada.avaliacao.profissionalNome}
                    </p>
                  </div>

                  <button
                    className="fechar-modal"
                    type="button"
                    onClick={fecharModeracao}
                    aria-label="Fechar janela"
                    disabled={salvandoModeracao}
                  >
                    ×
                  </button>
                </div>

                <div className="moderacao-avaliacao-alerta">
                  {moderacaoSelecionada.visivel
                    ? "A avaliação voltará a ficar visível publicamente e poderá voltar a compor a média do profissional."
                    : "A avaliação deixará de aparecer publicamente e não será considerada no cálculo da média do profissional."}
                </div>

                <div className="moderacao-avaliacao-motivo">
                  <label htmlFor="motivo-moderacao-avaliacao">
                    Motivo da ação *
                  </label>

                  <textarea
                    id="motivo-moderacao-avaliacao"
                    value={motivo}
                    onChange={(event) => setMotivo(event.target.value)}
                    placeholder="Descreva o motivo da moderação..."
                    rows={4}
                    maxLength={1000}
                    required
                    disabled={salvandoModeracao}
                  />

                  <span>{motivo.length}/1000 caracteres</span>
                </div>

                {erroModeracao && (
                  <div className="mensagem-erro" role="alert">
                    {erroModeracao}
                  </div>
                )}

                <div className="modal-acoes">
                  <button
                    className="btn-secondary"
                    type="button"
                    onClick={fecharModeracao}
                    disabled={salvandoModeracao}
                  >
                    Cancelar
                  </button>

                  <button
                    className={
                      moderacaoSelecionada.visivel
                        ? "btn-confirmar-restauracao"
                        : "btn-confirmar-ocultacao"
                    }
                    type="submit"
                    disabled={salvandoModeracao || !motivo.trim()}
                  >
                    {salvandoModeracao
                      ? "Salvando..."
                      : moderacaoSelecionada.visivel
                        ? "Confirmar restauração"
                        : "Confirmar ocultação"}
                  </button>
                </div>
              </form>
            </div>
          )}

          {historicoSelecionado && (
            <div className="modal-overlay">
              <div
                className="modal-conteudo modal-historico-avaliacao"
                role="dialog"
                aria-modal="true"
                aria-labelledby="titulo-historico-avaliacao"
              >
                <div className="modal-avaliacao-cabecalho">
                  <div>
                    <span className="section-eyebrow">
                      AUDITORIA ADMINISTRATIVA
                    </span>

                    <h2 id="titulo-historico-avaliacao">
                      Histórico de moderação
                    </h2>

                    <p>
                      Avaliação #{historicoSelecionado.id.slice(0, 8).toUpperCase()}
                    </p>
                  </div>

                  <button
                    className="fechar-modal"
                    type="button"
                    onClick={fecharHistorico}
                    aria-label="Fechar histórico"
                  >
                    ×
                  </button>
                </div>

                {carregandoHistorico && (
                  <div className="estado-profissionais">
                    Consultando histórico...
                  </div>
                )}

                {!carregandoHistorico && erroHistorico && (
                  <div className="mensagem-erro" role="alert">
                    {erroHistorico}
                  </div>
                )}

                {!carregandoHistorico &&
                  !erroHistorico &&
                  historico.length === 0 && (
                    <div className="estado-profissionais">
                      <strong>Nenhuma moderação registrada.</strong>
                      <p>
                        Esta avaliação ainda não possui alterações de visibilidade.
                      </p>
                    </div>
                  )}

                {!carregandoHistorico &&
                  !erroHistorico &&
                  historico.length > 0 && (
                    <div className="lista-historico-avaliacao">
                      {historico.map((registro) => (
                        <article
                          className="historico-avaliacao-item"
                          key={registro.id}
                        >
                          <div className="historico-avaliacao-topo">
                            <div className="historico-avaliacao-transicao">
                              <span
                                className={`status-avaliacao ${
                                  registro.visibilidadeAnterior
                                    ? "visivel"
                                    : "oculta"
                                }`}
                              >
                                {registro.visibilidadeAnterior
                                  ? "Visível"
                                  : "Oculta"}
                              </span>

                              <span aria-hidden="true">→</span>

                              <span
                                className={`status-avaliacao ${
                                  registro.visibilidadeNova
                                    ? "visivel"
                                    : "oculta"
                                }`}
                              >
                                {registro.visibilidadeNova
                                  ? "Visível"
                                  : "Oculta"}
                              </span>
                            </div>

                            <time>{formatarData(registro.criadoEm)}</time>
                          </div>

                          <div className="historico-avaliacao-detalhes">
                            <strong>
                              Responsável:{" "}
                              {registro.administradorNome || "Não informado"}
                            </strong>

                            <p>{registro.motivo}</p>
                          </div>
                        </article>
                      ))}
                    </div>
                  )}

                <div className="modal-acoes">
                  <button
                    className="btn-secondary"
                    type="button"
                    onClick={fecharHistorico}
                  >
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
