const API_BASE_URL = (
  import.meta.env.VITE_API_BASE_URL || "https://conectaobra-api.onrender.com/api"
).replace(/\/+$/, "");

export interface AuthTokenResponse {
  accessToken: string;
  tokenType: string;
  expiresInSeconds: number;
}

export interface Usuario {
  id: string;
  nome?: string;
  email: string;
  telefone?: string;
  tipo: string;
  ativo: boolean;
}

async function processarResposta<T>(response: Response): Promise<T> {
  const contentType = response.headers.get("content-type");
  let data: unknown;

  if (contentType?.includes("application/json")) {
    data = await response.json();
  } else {
    data = await response.text();
  }

  if (!response.ok) {
    const mensagem =
      typeof data === "object" && data !== null && "message" in data
        ? String(data.message)
        : typeof data === "string" && data.trim()
          ? data
          : `Falha na API (HTTP ${response.status}).`;

    throw new Error(mensagem);
  }

  return data as T;
}

export async function loginApi(
  email: string,
  senha: string,
): Promise<AuthTokenResponse> {
  const response = await fetch(`${API_BASE_URL}/auth/login`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      Accept: "application/json",
    },
    body: JSON.stringify({ email, senha }),
  });

  return processarResposta<AuthTokenResponse>(response);
}

export async function obterUsuarioAtual(
  token: string,
): Promise<Usuario> {
  const response = await fetch(`${API_BASE_URL}/auth/me`, {
    method: "GET",
    headers: {
      Authorization: `Bearer ${token}`,
      Accept: "application/json",
    },
  });

  return processarResposta<Usuario>(response);
}