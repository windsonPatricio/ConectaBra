
const API_BASE_URL = (
  import.meta.env.VITE_API_BASE_URL || "http://localhost:8080/api"
).replace(/\/+$/, "");

export interface AvaliacaoAdmin {
  id: string;
  solicitacaoId: string;
  clienteId: string;
  clienteNome: string;
  profissionalId: string;
  profissionalNome: string;
  nota: number;
  comentario: string | null;
  visivel: boolean;
  criadaEm: string;
}

export interface PaginaAvaliacoesAdmin {
  content: AvaliacaoAdmin[];
  totalElements: number;
  totalPages: number;
  number: number;
  size: number;
  numberOfElements: number;
  first: boolean;
  last: boolean;
  empty: boolean;
}

export interface FiltroAvaliacoesAdmin {
  pagina?: number;
  tamanho?: number;
  visivel?: boolean;
}

export interface ModeracaoAvaliacaoRequest {
  visivel: boolean;
  motivo: string;
}

export interface HistoricoModeracaoAvaliacaoAdmin {
  id: string;
  avaliacaoId: string;
  administradorId: string;
  administradorNome: string;
  visibilidadeAnterior: boolean;
  visibilidadeNova: boolean;
  motivo: string;
  criadoEm: string;
}

async function extrairErro(response: Response): Promise<string> {
  const texto = await response.text();

  if (!texto) {
    return `Erro na consulta. HTTP ${response.status}.`;
  }

  try {
    const dados = JSON.parse(texto) as {
      message?: string;
      detail?: string;
      error?: string;
    };

    return (
      dados.message ||
      dados.detail ||
      dados.error ||
      `Erro na consulta. HTTP ${response.status}.`
    );
  } catch {
    return texto;
  }
}

/**
 * Lista as avaliações administrativas.
 * Sem o filtro visivel, retorna todas.
 */
export async function listarAvaliacoesAdmin(
  token: string,
  filtro: FiltroAvaliacoesAdmin = {}
): Promise<PaginaAvaliacoesAdmin> {
  const parametros = new URLSearchParams();

  parametros.set("page", String(filtro.pagina ?? 0));
  parametros.set("size", String(filtro.tamanho ?? 10));

  if (filtro.visivel !== undefined) {
    parametros.set("visivel", String(filtro.visivel));
  }

  const response = await fetch(
    `${API_BASE_URL}/admin/avaliacoes?${parametros.toString()}`,
    {
      method: "GET",
      headers: {
        Authorization: `Bearer ${token}`,
        Accept: "application/json",
      },
    }
  );

  if (!response.ok) {
    throw new Error(await extrairErro(response));
  }

  return response.json() as Promise<PaginaAvaliacoesAdmin>;
}

/**
 * Altera a visibilidade de uma avaliação.
 * O motivo é obrigatório para registrar a auditoria.
 */
export async function moderarAvaliacaoAdmin(
  token: string,
  avaliacaoId: string,
  dados: ModeracaoAvaliacaoRequest
): Promise<AvaliacaoAdmin> {
  const response = await fetch(
    `${API_BASE_URL}/admin/avaliacoes/${avaliacaoId}/visibilidade`,
    {
      method: "PATCH",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json; charset=utf-8",
        Accept: "application/json",
      },
      body: JSON.stringify(dados),
    }
  );

  if (!response.ok) {
    throw new Error(await extrairErro(response));
  }

  return response.json() as Promise<AvaliacaoAdmin>;
}

/**
 * Consulta o histórico de moderação de uma avaliação.
 */
export async function listarHistoricoModeracaoAvaliacaoAdmin(
  token: string,
  avaliacaoId: string
): Promise<HistoricoModeracaoAvaliacaoAdmin[]> {
  const response = await fetch(
    `${API_BASE_URL}/admin/avaliacoes/${avaliacaoId}/historico`,
    {
      method: "GET",
      headers: {
        Authorization: `Bearer ${token}`,
        Accept: "application/json",
      },
    }
  );

  if (!response.ok) {
    throw new Error(await extrairErro(response));
  }

  return response.json() as Promise<HistoricoModeracaoAvaliacaoAdmin[]>;
}
