import { useState, type FormEvent } from "react";
import { useAuth } from "../auth/AuthContext";

export default function LoginPage() {
  const { login } = useAuth();

  const [email, setEmail] = useState("");
  const [senha, setSenha] = useState("");
  const [mostrarSenha, setMostrarSenha] = useState(false);
  const [carregando, setCarregando] = useState(false);
  const [erro, setErro] = useState("");

  async function handleSubmit(
    event: FormEvent<HTMLFormElement>,
  ) {
    event.preventDefault();
    setErro("");

    if (!email.trim() || !senha) {
      setErro("Informe seu e-mail e sua senha.");
      return;
    }

    setCarregando(true);

    try {
      await login(email.trim(), senha);
    } catch (error) {
      setErro(
        error instanceof Error
          ? error.message
          : "Não foi possível realizar o login.",
      );
    } finally {
      setCarregando(false);
    }
  }

  return (
    <main className="login-layout">
      <section className="login-brand">
        <div className="brand-content">
          <div className="brand-mark">C</div>

          <span className="brand-name">ConectaObra</span>

          <h1>
            Gestão inteligente
            <br />
            para conectar
            <br />
            grandes projetos.
          </h1>

          <p>
            Administração de profissionais, solicitações
            e atividades da plataforma em um único lugar.
          </p>

          <div className="brand-footer">
            Plataforma de gestão ConectaObra
          </div>
        </div>
      </section>

      <section className="login-area">
        <div className="login-card">
          <div className="login-heading">
            <span className="eyebrow">ÁREA RESTRITA</span>

            <h2>Bem-vindo de volta</h2>

            <p>
              Entre com suas credenciais de administrador.
            </p>
          </div>

          <form onSubmit={handleSubmit}>
            <label htmlFor="email">E-mail</label>

            <input
              id="email"
              type="email"
              value={email}
              onChange={(event) => setEmail(event.target.value)}
              placeholder="admin@conectaobra.com"
              autoComplete="username"
              required
            />

            <label htmlFor="senha">Senha</label>

            <div className="password-field">
              <input
                id="senha"
                type={mostrarSenha ? "text" : "password"}
                value={senha}
                onChange={(event) => setSenha(event.target.value)}
                placeholder="Digite sua senha"
                autoComplete="current-password"
                required
              />

              <button
                type="button"
                className="password-toggle"
                onClick={() => setMostrarSenha(!mostrarSenha)}
                aria-label={
                  mostrarSenha ? "Ocultar senha" : "Mostrar senha"
                }
              >
                {mostrarSenha ? "Ocultar" : "Mostrar"}
              </button>
            </div>

            {erro && (
              <div className="login-error" role="alert">
                {erro}
              </div>
            )}

            <button
              type="submit"
              className="login-button"
              disabled={carregando}
            >
              {carregando
                ? "Verificando acesso..."
                : "Entrar no painel"}
            </button>
          </form>

          <div className="login-security">
            <span>🔒</span>
            Acesso protegido para administradores.
          </div>
        </div>

        <footer className="login-copyright">
          © 2026 ConectaObra. Todos os direitos reservados.
        </footer>
      </section>
    </main>
  );
}