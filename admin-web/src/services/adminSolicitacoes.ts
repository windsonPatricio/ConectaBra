
const API_BASE_URL = (
  import.meta.env.VITE_API_BASE_URL || "http://localhost:8080/api"
).replace(/\/+$/, "");

export type StatusSolicitacao =
  | "PENDENTE"
  | "ACEITA"
  | "RECUSADA"
  | "EM_NEGOCIACAO"
  | "EM_EXECUCAO"
  | "AGUARDANDO_CONFIRMACAO"
  | "CONCLUIDA"
  | "CANCELADA";

export interface SolicitacaoAdmin {
  id: string;
  clienteId: string;
  clienteNome: string;
  profissionalId: string;
  profissionalNome: string;
  categoriaId: string;
  categoriaNome: string;
  descricao: string;
  localServico: string;
  status: StatusSolicitacao;
  criadaEm: string;
  atualizadaEm: string;
}

export interface PaginaSolicitacoes {
  content: SolicitacaoAdmin[];
  totalElements: number;
  totalPages: number;
  number: number;
  size: number;
  numberOfElements: number;
  first: boolean;
  last: boolean;
  empty: boolean;
}

export interface FiltroSolicitacoes {
  pagina?: number;
  tamanho?: number;
  status?: StatusSolicitacao;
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

export async function listarSolicitacoesAdmin(
  token: string,
  filtro: FiltroSolicitacoes = {}
): Promise<PaginaSolicitacoes> {
  const parametros = new URLSearchParams();

  parametros.set("page", String(filtro.pagina ?? 0));
  parametros.set("size", String(filtro.tamanho ?? 10));

  if (filtro.status) {
    parametros.set("status", filtro.status);
  }

  const response = await fetch(
    `${API_BASE_URL}/admin/solicitacoes?${parametros.toString()}`,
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

  return response.json() as Promise<PaginaSolicitacoes>;
}


export interface HistoricoSolicitacaoAdmin {
  id: string;
  statusAnterior: string | null;
  statusNovo: string;
  atorId: string;
  atorNome: string;
  motivo: string | null;
  criadoEm: string;
}

export async function obterDetalheSolicitacaoAdmin(
  token: string,
  solicitacaoId: string
): Promise<SolicitacaoAdmin> {
  const response = await fetch(
    `${API_BASE_URL}/solicitacoes/${solicitacaoId}`,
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

  return response.json() as Promise<SolicitacaoAdmin>;
}

export async function listarHistoricoSolicitacaoAdmin(
  token: string,
  solicitacaoId: string
): Promise<HistoricoSolicitacaoAdmin[]> {
  const response = await fetch(
    `${API_BASE_URL}/solicitacoes/${solicitacaoId}/historico`,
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

  return response.json() as Promise<HistoricoSolicitacaoAdmin[]>;
}

