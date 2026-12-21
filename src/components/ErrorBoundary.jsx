import React from "react";

export default class ErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false };
  }

  static getDerivedStateFromError() {
    return { hasError: true };
  }

  componentDidCatch(error, info) {
    console.error("DVX.exe interface error:", error, info);
  }

  render() {
    if (this.state.hasError) {
      return (
        <main className="fatal-error">
          <div className="fatal-mark">D<span>.</span></div>
          <p className="section-kicker">DVX SYSTEM RECOVERY</p>
          <h1>Ops. Essa tela encontrou um erro.</h1>
          <p>O restante do navegador continua funcionando. Atualize a página para tentar carregar o DVX.exe novamente.</p>
          <button className="primary-button" onClick={() => window.location.reload()}>Recarregar DVX.exe</button>
        </main>
      );
    }
    return this.props.children;
  }
}
