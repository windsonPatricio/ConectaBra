import { useEffect, useState } from "react";
import { useAuth } from "../auth/AuthContext";
import {
  alterarSituacaoProfissional,
  listarHistoricoProfissional,
  listarTodosProfissionais,
  type HistoricoProfissional,
  type ProfissionalPendente,
} from "../services/adminProfissionais";
import "../App.css";
import "./ProfissionaisPage.css";

interface ProfissionaisPageProps {
  token: string;
  onVoltar: () => void;
  onSolicitacoes: () => void;
  onAvaliacoes: () => void;
}

type FiltroSituacao = "TODOS" | "PENDENTE" | "ATIVO" | "SUSPENSO";

const filtros: { valor: FiltroSituacao; rotulo: string }[] = [
  { valor: "PENDENTE", rotulo: "Pendentes" },
  { valor: "ATIVO", rotulo: "Ativos" },
  { valor: "SUSPENSO", rotulo: "Suspensos" },
  { valor: "TODOS", rotulo: "Todos" },
];

function formatarData(data: string | null | undefined): string {
  if (!data) return "Não informada";
  const dataConvertida = new Date(data);
  if (Number.isNaN(dataConvertida.getTime())) return data;
  return dataConvertida.toLocaleDateString("pt-BR");
}

function formatarDataHora(data: string | null | undefined): string {
  if (!data) return "Data não informada";
  const dataConvertida = new Date(data);
  if (Number.isNaN(dataConvertida.getTime())) return data;
  return dataConvertida.toLocaleString("pt-BR", {
    dateStyle: "short",
    timeStyle: "short",
  });
}

function obterClasseSituacao(situacao: string): string {
  return `status-profissional status-${situacao.toLowerCase()}`;
}

export default function ProfissionaisPage({
  token,
  onVoltar,
  onSolicitacoes,
  onAvaliacoes,
}: ProfissionaisPageProps) {
  const { usuario, logout } = useAuth();

  const [profissionais, setProfissionais] = useState<ProfissionalPendente[]>([]);
  const [carregando, setCarregando] = useState(true);
  const [erro, setErro] = useState("");
  const [tentativa, setTentativa] = useState(0);
  const [filtroSituacao, setFiltroSituacao] = useState<FiltroSituacao>("PENDENTE");

  const [processandoId, setProcessandoId] = useState<string | null>(null);
  const [profissionalSuspensao, setProfissionalSuspensao] =
    useState<ProfissionalPendente | null>(null);
  const [motivoSuspensao, setMotivoSuspensao] = useState("");
  const [profissionalReativacao, setProfissionalReativacao] =
    useState<ProfissionalPendente | null>(null);
  const [motivoReativacao, setMotivoReativacao] = useState("");
  const [erroAcao, setErroAcao] = useState("");
  const [mensagemSucesso, setMensagemSucesso] = useState("");

  const [profissionalHistorico, setProfissionalHistorico] =
    useState<ProfissionalPendente | null>(null);
  const [historico, setHistorico] = useState<HistoricoProfissional[]>([]);
  const [carregandoHistorico, setCarregandoHistorico] = useState(false);
  const [erroHistorico, setErroHistorico] = useState("");

  useEffect(() => {
    let ativo = true;

    async function carregarProfissionais() {
      setCarregando(true);
      setErro("");
      try {
        const dados = await listarTodosProfissionais(token);
        if (ativo) setProfissionais(dados);
      } catch (error) {
        if (ativo) {
          setErro(
            error instanceof Error
              ? error.message
              : "Erro ao carregar profissionais."
          );
        }
      } finally {
        if (ativo) setCarregando(false);
      }
    }

    void carregarProfissionais();
    return () => {
      ativo = false;
    };
  }, [token, tentativa]);

  const quantidadePendentes = profissionais.filter(
    (item) => item.situacao === "PENDENTE"
  ).length;
  const quantidadeAtivos = profissionais.filter(
    (item) => item.situacao === "ATIVO"
  ).length;
  const quantidadeSuspensos = profissionais.filter(
    (item) => item.situacao === "SUSPENSO"
  ).length;

  const profissionaisFiltrados =
    filtroSituacao === "TODOS"
      ? profissionais
      : profissionais.filter((item) => item.situacao === filtroSituacao);

  async function aprovarProfissional(profissional: ProfissionalPendente) {
    const confirmado = window.confirm(
      `Deseja realmente aprovar o cadastro de ${profissional.nome}?`
    );
    if (!confirmado) return;

    setProcessandoId(profissional.id);
    setErroAcao("");
    setMensagemSucesso("");
    try {
      await alterarSituacaoProfissional(
        token,
        profissional.id,
        "ATIVO",
        "Cadastro aprovado pela administração."
      );
      setProfissionais((atuais) =>
        atuais.map((item) =>
          item.id === profissional.id ? { ...item, situacao: "ATIVO" } : item
        )
      );
      setMensagemSucesso(`${profissional.nome} foi aprovado com sucesso!`);
    } catch (error) {
      setErroAcao(
        error instanceof Error
          ? error.message
          : "Não foi possível aprovar o profissional."
      );
    } finally {
      setProcessandoId(null);
    }
  }

  async function confirmarReativacao() {
    if (!profissionalReativacao) return;

    const motivo = motivoReativacao.trim();

    if (!motivo) {
      setErroAcao("Informe a justificativa da reativação.");
      return;
    }

    setProcessandoId(profissionalReativacao.id);
    setErroAcao("");
    setMensagemSucesso("");

    try {
      await alterarSituacaoProfissional(
        token,
        profissionalReativacao.id,
        "ATIVO",
        motivo
      );

      setProfissionais((atuais) =>
        atuais.map((item) =>
          item.id === profissionalReativacao.id
            ? { ...item, situacao: "ATIVO" }
            : item
        )
      );

      setMensagemSucesso(
        `${profissionalReativacao.nome} foi reativado com sucesso!`
      );

      setProfissionalReativacao(null);
      setMotivoReativacao("");
    } catch (error) {
      setErroAcao(
        error instanceof Error
          ? error.message
          : "Não foi possível reativar o profissional."
      );
    } finally {
      setProcessandoId(null);
    }
  }

  async function confirmarSuspensao() {
    if (!profissionalSuspensao) return;
    const motivo = motivoSuspensao.trim();
    if (!motivo) {
      setErroAcao("Informe o motivo da suspensão.");
      return;
    }

    setProcessandoId(profissionalSuspensao.id);
    setErroAcao("");
    setMensagemSucesso("");
    try {
      await alterarSituacaoProfissional(
        token,
        profissionalSuspensao.id,
        "SUSPENSO",
        motivo
      );
      setProfissionais((atuais) =>
        atuais.map((item) =>
          item.id === profissionalSuspensao.id
            ? { ...item, situacao: "SUSPENSO" }
            : item
        )
      );
      setMensagemSucesso(`${profissionalSuspensao.nome} foi suspenso.`);
      setProfissionalSuspensao(null);
      setMotivoSuspensao("");
    } catch (error) {
      setErroAcao(
        error instanceof Error
          ? error.message
          : "Não foi possível suspender o profissional."
      );
    } finally {
      setProcessandoId(null);
    }
  }

  async function abrirHistorico(profissional: ProfissionalPendente) {
    setProfissionalHistorico(profissional);
    setHistorico([]);
    setErroHistorico("");
    setCarregandoHistorico(true);
    try {
      const dados = await listarHistoricoProfissional(token, profissional.id);
      setHistorico(dados);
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
    setProfissionalHistorico(null);
    setHistorico([]);
    setErroHistorico("");
  }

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
          <button className="nav-item active" type="button" aria-current="page">
            <span>♙</span> Profissionais
          </button>
          <button
            className="nav-item"
            type="button"
            onClick={onSolicitacoes}
          >
            <span>▤</span>
            Solicitações
            <small>Gerenciar</small>
          </button>

          <button
            className="nav-item"
            type="button"
            onClick={onAvaliacoes}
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
            <h1>Profissionais</h1>
          </div>
          <div className="header-user">
            <span className="status-dot" /> Sessão administrativa ativa
          </div>
        </header>

        <section className="profissionais-page">
          <div className="profissionais-header">
            <div>
              <span className="section-eyebrow">ADMINISTRAÇÃO</span>
              <h2>Gestão de profissionais</h2>
              <p>
                Consulte cadastros, acompanhe situações e verifique o histórico
                de alterações administrativas.
              </p>
            </div>
            <div className="profissionais-actions">
              <button
                className="btn-secondary"
                onClick={() => setTentativa((valor) => valor + 1)}
                disabled={carregando || processandoId !== null}
                type="button"
              >
                Atualizar
              </button>
            </div>
          </div>

          <div className="profissionais-indicadores">
            <div className="indicador-profissional">
              <span>Pendentes</span>
              <strong>{carregando ? "..." : quantidadePendentes}</strong>
            </div>
            <div className="indicador-profissional">
              <span>Ativos</span>
              <strong>{carregando ? "..." : quantidadeAtivos}</strong>
            </div>
            <div className="indicador-profissional">
              <span>Suspensos</span>
              <strong>{carregando ? "..." : quantidadeSuspensos}</strong>
            </div>
            <div className="indicador-profissional">
              <span>Total de profissionais</span>
              <strong>{carregando ? "..." : profissionais.length}</strong>
            </div>
          </div>

          {mensagemSucesso && (
            <div className="mensagem-sucesso" role="status">
              {mensagemSucesso}
            </div>
          )}
          {erroAcao && !profissionalSuspensao && (
            <div className="mensagem-erro" role="alert">
              {erroAcao}
            </div>
          )}

          <div className="filtros-profissionais" aria-label="Filtrar profissionais">
            {filtros.map((filtro) => (
              <button
                key={filtro.valor}
                type="button"
                className={
                  filtroSituacao === filtro.valor
                    ? "filtro-profissional ativo"
                    : "filtro-profissional"
                }
                onClick={() => setFiltroSituacao(filtro.valor)}
                aria-pressed={filtroSituacao === filtro.valor}
              >
                {filtro.rotulo}
              </button>
            ))}
          </div>

          {carregando && (
            <div className="estado-profissionais">Carregando profissionais...</div>
          )}
          {!carregando && erro && (
            <div className="estado-profissionais estado-erro">
              <strong>Não foi possível carregar os profissionais.</strong>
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
          {!carregando && !erro && profissionaisFiltrados.length === 0 && (
            <div className="estado-profissionais">
              <strong>
                {filtroSituacao === "PENDENTE"
                  ? "Nenhum cadastro pendente."
                  : "Nenhum profissional encontrado nesta situação."}
              </strong>
              <p>Selecione outro filtro para consultar os demais profissionais.</p>
            </div>
          )}

          {!carregando && !erro && profissionaisFiltrados.length > 0 && (
            <div className="lista-profissionais">
              {profissionaisFiltrados.map((profissional) => (
                <article className="profissional-card" key={profissional.id}>
                  <div className="profissional-card-topo">
                    <div className="profissional-avatar">
                      {profissional.nome?.charAt(0).toUpperCase() || "P"}
                    </div>
                    <div className="profissional-identificacao">
                      <h3>{profissional.nome}</h3>
                      <span>{profissional.email}</span>
                    </div>
                    <span className={obterClasseSituacao(profissional.situacao)}>
                      {profissional.situacao}
                    </span>
                  </div>

                  <div className="profissional-detalhes">
                    <div>
                      <span>Município</span>
                      <strong>
                        {profissional.municipio || "Não informado"}
                        {profissional.uf ? ` / ${profissional.uf}` : ""}
                      </strong>
                    </div>
                    <div>
                      <span>WhatsApp</span>
                      <strong>{profissional.whatsappE164 || "Não informado"}</strong>
                    </div>
                    <div>
                      <span>Data do cadastro</span>
                      <strong>{formatarData(profissional.criadoEm)}</strong>
                    </div>
                  </div>

                  {profissional.descricao && (
                    <div className="profissional-descricao">
                      <span>Descrição profissional</span>
                      <p>{profissional.descricao}</p>
                    </div>
                  )}

                  <div className="profissional-acoes">
                    {profissional.situacao === "PENDENTE" && (
                      <button
                        className="btn-aprovar"
                        type="button"
                        disabled={processandoId !== null}
                        onClick={() => void aprovarProfissional(profissional)}
                      >
                        {processandoId === profissional.id
                          ? "Processando..."
                          : "✓ Aprovar cadastro"}
                      </button>
                    )}

                    {profissional.situacao !== "SUSPENSO" && (
                      <button
                        className="btn-suspender"
                        type="button"
                        disabled={processandoId !== null}
                        onClick={() => {
                          setProfissionalSuspensao(profissional);
                          setMotivoSuspensao("");
                          setErroAcao("");
                        }}
                      >
                        Suspender
                      </button>
                    )}

                    {profissional.situacao === "SUSPENSO" && (
                      <button
                        className="btn-aprovar"
                        type="button"
                        disabled={processandoId !== null}
                        onClick={() => {
                          setProfissionalReativacao(profissional);
                          setMotivoReativacao("");
                          setErroAcao("");
                        }}
                      >
                        ↻ Reativar profissional
                      </button>
                    )}
                    <button
                      className="btn-historico"
                      type="button"
                      onClick={() => void abrirHistorico(profissional)}
                    >
                      <span aria-hidden="true">↺</span> Ver histórico
                    </button>
                  </div>
                </article>
              ))}
            </div>
          )}

          {profissionalSuspensao && (
            <div className="modal-overlay">
              <div
                className="modal-conteudo"
                role="dialog"
                aria-modal="true"
                aria-labelledby="titulo-suspensao"
              >
                <h2 id="titulo-suspensao">Suspender profissional</h2>
                <p>
                  Você está suspendendo o cadastro de{" "}
                  <strong>{profissionalSuspensao.nome}</strong>.
                </p>
                <label htmlFor="motivo-suspensao">Motivo da suspensão</label>
                <textarea
                  id="motivo-suspensao"
                  value={motivoSuspensao}
                  onChange={(event) => setMotivoSuspensao(event.target.value)}
                  placeholder="Descreva o motivo da suspensão..."
                  rows={4}
                  disabled={processandoId !== null}
                />
                {erroAcao && (
                  <div className="mensagem-erro" role="alert">{erroAcao}</div>
                )}
                <div className="modal-acoes">
                  <button
                    className="btn-secondary"
                    type="button"
                    onClick={() => {
                      setProfissionalSuspensao(null);
                      setErroAcao("");
                      setMotivoSuspensao("");
                    }}
                    disabled={processandoId !== null}
                  >
                    Cancelar
                  </button>
                  <button
                    className="btn-suspender"
                    type="button"
                    disabled={processandoId !== null}
                    onClick={() => void confirmarSuspensao()}
                  >
                    {processandoId ? "Processando..." : "Confirmar suspensão"}
                  </button>
                </div>
              </div>
            </div>
          )}
          {profissionalReativacao && (
            <div className="modal-overlay">
              <div
                className="modal-conteudo"
                role="dialog"
                aria-modal="true"
                aria-labelledby="titulo-reativacao"
              >
                <h2 id="titulo-reativacao">Reativar profissional</h2>

                <p>
                  Você está reativando o cadastro de{" "}
                  <strong>{profissionalReativacao.nome}</strong>.
                </p>

                <label htmlFor="motivo-reativacao">
                  Justificativa da reativação
                </label>

                <textarea
                  id="motivo-reativacao"
                  value={motivoReativacao}
                  onChange={(event) => setMotivoReativacao(event.target.value)}
                  placeholder="Descreva a justificativa para reativar este profissional..."
                  rows={4}
                  disabled={processandoId !== null}
                />

                {erroAcao && (
                  <div className="mensagem-erro" role="alert">
                    {erroAcao}
                  </div>
                )}

                <div className="modal-acoes">
                  <button
                    className="btn-secondary"
                    type="button"
                    onClick={() => {
                      setProfissionalReativacao(null);
                      setMotivoReativacao("");
                      setErroAcao("");
                    }}
                    disabled={processandoId !== null}
                  >
                    Cancelar
                  </button>

                  <button
                    className="btn-aprovar"
                    type="button"
                    disabled={processandoId !== null}
                    onClick={() => void confirmarReativacao()}
                  >
                    {processandoId === profissionalReativacao.id
                      ? "Processando..."
                      : "Confirmar reativação"}
                  </button>
                </div>
              </div>
            </div>
          )}

          {profissionalHistorico && (
            <div className="modal-overlay">
              <div
                className="modal-conteudo modal-historico"
                role="dialog"
                aria-modal="true"
                aria-labelledby="titulo-historico"
              >
                <div className="modal-historico-cabecalho">
                  <div>
                    <span className="section-eyebrow">AUDITORIA</span>
                    <h2 id="titulo-historico">Histórico do profissional</h2>
                    <p>
                      {profissionalHistorico.nome}
                      <br />
                      {profissionalHistorico.email}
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
                  <div className="estado-profissionais">Carregando histórico...</div>
                )}
                {!carregandoHistorico && erroHistorico && (
                  <div className="mensagem-erro" role="alert">{erroHistorico}</div>
                )}
                {!carregandoHistorico && !erroHistorico && historico.length === 0 && (
                  <div className="estado-profissionais">
                    <strong>Nenhuma alteração registrada.</strong>
                    <p>
                      Este profissional ainda não possui alterações de situação
                      no histórico administrativo.
                    </p>
                  </div>
                )}
                {!carregandoHistorico && !erroHistorico && historico.length > 0 && (
                  <div className="lista-historico">
                    {historico.map((registro) => (
                      <article className="historico-item" key={registro.id}>
                        <div className="historico-item-topo">
                          <div className="historico-transicao">
                            <span className="historico-situacao-anterior">
                              {registro.situacaoAnterior || "CADASTRO"}
                            </span>
                            <span aria-hidden="true">→</span>
                            <span className={obterClasseSituacao(registro.situacaoNova)}>
                              {registro.situacaoNova}
                            </span>
                          </div>
                          <time>{formatarDataHora(registro.criadoEm)}</time>
                        </div>
                        <div className="historico-detalhes">
                          <div>
                            <span>Administrador responsável</span>
                            <strong>{registro.administradorNome}</strong>
                          </div>
                          <div>
                            <span>Motivo registrado</span>
                            <p>{registro.motivo || "Nenhum motivo informado."}</p>
                          </div>
                        </div>
                      </article>
                    ))}
                  </div>
                )}
                <div className="modal-acoes">
                  <button className="btn-secondary" type="button" onClick={fecharHistorico}>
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
