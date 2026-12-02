
const API_BASE_URL = (
  import.meta.env.VITE_API_BASE_URL || "http://localhost:8080/api"
).replace(/\/+$/, "");

export interface ProfissionalPendente {
  id: string;
  usuarioId: string;
  nome: string;
  email: string;
  descricao: string | null;
  whatsappE164: string | null;
  municipio: string | null;
  uf: string | null;
  fotoUrl: string | null;
  situacao: string;
  criadoEm: string;
}

async function extrairErro(response: Response): Promise<string> {
  const texto = await response.text();

  if (!texto) {
    return `Erro na requisição: HTTP ${response.status}`;
  }

  try {
    const dados = JSON.parse(texto);
    return dados.message || dados.mensagem || texto;
  } catch {
    return texto;
  }
}

export async function listarProfissionaisPendentes(
  token: string
): Promise<ProfissionalPendente[]> {
  const response = await fetch(
    `${API_BASE_URL}/admin/profissionais/pendentes`,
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

  return response.json() as Promise<ProfissionalPendente[]>;

}


export async function alterarSituacaoProfissional(
  token: string,
  profissionalId: string,
  situacao: "ATIVO" | "SUSPENSO",
  motivo: string
): Promise<void> {
  const response = await fetch(
    `${API_BASE_URL}/admin/profissionais/${profissionalId}/situacao`,
    {
      method: "PATCH",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
        Accept: "application/json",
      },
      body: JSON.stringify({
        situacao,
        motivo,
      }),
    }
  );

  if (!response.ok) {
    throw new Error(await extrairErro(response));
  }
}


export interface HistoricoProfissional {
  id: string;
  perfilProfissionalId: string;
  situacaoAnterior: string | null;
  situacaoNova: string;
  administradorId: string;
  administradorNome: string;
  motivo: string | null;
  criadoEm: string;
}

// LISTAR TODOS OS PROFISSIONAIS
export async function listarTodosProfissionais(
  token: string
): Promise<ProfissionalPendente[]> {
  const response = await fetch(
    `${API_BASE_URL}/admin/profissionais/todos`,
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

  return response.json() as Promise<ProfissionalPendente[]>;
}

// CONSULTAR HISTÓRICO DE UM PROFISSIONAL
export async function listarHistoricoProfissional(
  token: string,
  profissionalId: string
): Promise<HistoricoProfissional[]> {
  const response = await fetch(
    `${API_BASE_URL}/admin/profissionais/${profissionalId}/historico`,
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

  return response.json() as Promise<HistoricoProfissional[]>;
}


