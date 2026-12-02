import {
  createContext,
  useContext,
  useState,
  type ReactNode,
} from "react";

import {
  loginApi,
  obterUsuarioAtual,
  type Usuario,
} from "../services/api";

interface AuthContextData {
  usuario: Usuario | null;
  token: string | null;
  login: (email: string, senha: string) => Promise<void>;
  logout: () => void;
}

const AuthContext = createContext<AuthContextData | undefined>(undefined);

interface AuthProviderProps {
  children: ReactNode;
}

export function AuthProvider({ children }: AuthProviderProps) {
  const [usuario, setUsuario] = useState<Usuario | null>(null);
  const [token, setToken] = useState<string | null>(null);

  async function login(email: string, senha: string): Promise<void> {
    const resposta = await loginApi(email, senha);

    if (!resposta.accessToken) {
      throw new Error("O servidor não retornou um token válido.");
    }

    const usuarioAtual = await obterUsuarioAtual(
      resposta.accessToken,
    );

    if (!usuarioAtual.ativo) {
      throw new Error("Sua conta está inativa.");
    }

    if (usuarioAtual.tipo !== "ADMIN") {
      throw new Error(
        "Acesso exclusivo para administradores do ConectaObra.",
      );
    }

    setToken(resposta.accessToken);
    setUsuario(usuarioAtual);
  }

  function logout(): void {
    setToken(null);
    setUsuario(null);
  }

  return (
    <AuthContext.Provider
      value={{ usuario, token, login, logout }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth(): AuthContextData {
  const context = useContext(AuthContext);

  if (!context) {
    throw new Error(
      "useAuth deve ser utilizado dentro de AuthProvider.",
    );
  }

  return context;
}