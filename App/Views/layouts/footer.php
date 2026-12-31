<?php
// Busca o nome do estabelecimento atual (com fallback seguro)
$estabFooter = ['nome' => 'Estabelecimento'];
if (class_exists('\App\Models\Estabelecimento')) {
    $estabFooter = \App\Models\Estabelecimento::getAtual();
}
$nomeEstabFooter = $estabFooter['nome'] ?? 'Estabelecimento';
$versaoSistema   = defined('APP_VERSION') ? APP_VERSION : '1.0.0';
?>

</main><!-- /fim main.container -->

<!-- RODAPÉ PROFISSIONAL -->
<footer class="app-footer bg-dark text-white-50 py-3 mt-4 no-print-footer">
    <div class="container-fluid px-4">
        <div class="row align-items-center gy-2">
            
            <!-- Esquerda: Sistema e Estabelecimento -->
            <div class="col-12 col-lg-5 text-center text-lg-start">
                <div class="fw-bold text-white">
                    <i class="bi bi-journal-check text-warning me-1"></i>
                    GICOD <span class="fw-normal text-white-50">— Gerenciamento Inteligente de Comandas Digitais</span>
                </div>
                <small class="d-block">
                    Estabelecimento: <strong class="text-light"><?= htmlspecialchars($nomeEstabFooter) ?></strong>
                </small>
            </div>

            <!-- Centro/Direita: Versão, Desenvolvedor e Relógio -->
            <div class="col-12 col-lg-7 text-center text-lg-end">
                <div class="d-flex flex-wrap justify-content-center justify-content-lg-end align-items-center gap-3 small">
                    <span>
                        <i class="bi bi-tag me-1"></i> Versão <strong class="text-light"><?= htmlspecialchars($versaoSistema) ?></strong>
                    </span>
                    <span class="d-none d-md-inline text-secondary">|</span>
                    <span>
                        <i class="bi bi-code-slash me-1"></i> Desenvolvido por <strong class="text-light">Empresa Teste</strong>
                    </span>
                    <span class="d-none d-md-inline text-secondary">|</span>
                    <span>
                        <i class="bi bi-clock me-1"></i> <span id="relogio-sistema" class="text-light fw-semibold">--/--/---- --:--:--</span>
                    </span>
                </div>
            </div>

        </div>
    </div>
</footer>

<style>
    /* Garante que o rodapé fique sempre no final da página */
    body {
        display: flex;
        flex-direction: column;
        min-height: 100vh;
    }
    main.container, main.container-fluid {
        flex: 1 0 auto;
    }
    .app-footer {
        flex-shrink: 0;
        border-top: 3px solid #198754; /* verde esmeralda do sistema */
        font-size: 0.85rem;
    }

    /* Oculta o rodapé na impressão de relatórios/cupons */
    @media print {
        .app-footer {
            display: none !important;
        }
    }
</style>

<!-- Scripts Globais -->
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/js/bootstrap.bundle.min.js"></script>
<script src="<?= BASE_URL ?>/js/app.js"></script>

<!-- Relógio em Tempo Real -->
<script>
    function atualizarRelogioSistema() {
        const el = document.getElementById('relogio-sistema');
        if (!el) return;

        const agora = new Date();
        const data = agora.toLocaleDateString('pt-BR'); // dd/mm/aaaa
        const hora = agora.toLocaleTimeString('pt-BR', { hour12: false }); // HH:mm:ss

        el.innerText = `${data} ${hora}`;
    }

    atualizarRelogioSistema();
    setInterval(atualizarRelogioSistema, 1000);
</script>

</body>
</html>