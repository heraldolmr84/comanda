<?php
require_once __DIR__ . '/../../../Core/Auth.php';
\Core\Auth::check(); // Bloqueia quem não está logado
require_once __DIR__ . '/../layouts/header.php';
?>

<div class="container">

    <?php if (!$caixa_aberto): ?>
        <div id="alerta-caixa" class="alert alert-danger d-flex justify-content-between align-items-center shadow-sm">
            <span class="fs-5"><i class="bi bi-exclamation-octagon-fill"></i> O CAIXA ESTÁ FECHADO. As mesas não podem ser
                abertas.</span>
            <a href="<?= BASE_URL ?>/caixa" class="btn btn-dark fw-bold">Abrir Caixa Agora</a>
        </div>
    <?php endif; ?>

    <div class="d-flex justify-content-between align-items-center mb-4 mt-2">
        <h2 class="fw-bold"><i class="bi bi-grid-3x3-gap-fill"></i> Salão - Mesas</h2>
        <div>
            <!-- Botões restritos a Gerente/Admin -->
            <?php if (in_array($_SESSION['usuario_perfil'], ['admin', 'gerente'])): ?>
                <a href="<?= BASE_URL ?>/mesas/admin" class="btn btn-dark btn-sm me-2"><i class="bi bi-grid-3x3-gap"></i>
                    Mesas</a>
                <a href="<?= BASE_URL ?>/usuarios" class="btn btn-dark btn-sm me-2"><i class="bi bi-people"></i> Equipe</a>
                <a href="<?= BASE_URL ?>/cardapio" class="btn btn-dark btn-sm me-2"><i class="bi bi-journal-text"></i>
                    Cardápio</a>
                <a href="<?= BASE_URL ?>/estabelecimento" class="btn btn-dark btn-sm me-2">
                    <i class="bi bi-shop"></i> Estabelecimento
                </a>
                <a href="<?= BASE_URL ?>/relatorios" class="btn btn-info text-dark btn-sm fw-bold me-2">
                    <i class="bi bi-bar-chart-line-fill"></i> Relatórios
                </a>
            <?php endif; ?>

            <!-- Botão do Caixa (Gerente e Caixa) -->
            <?php if (in_array($_SESSION['usuario_perfil'], ['admin', 'gerente', 'caixa'])): ?>
                <a href="<?= BASE_URL ?>/caixa"
                    class="btn btn-<?= $caixa_aberto ? 'danger' : 'success' ?> btn-sm fw-bold me-2">
                    <i class="bi bi-safe"></i> <?= $caixa_aberto ? 'Fechar Caixa' : 'Abrir Caixa' ?>
                </a>
            <?php endif; ?>

            <!-- Botões liberados para todos (Garçom, Cozinha, etc) -->
            <a href="<?= BASE_URL ?>/balanca" class="btn btn-primary btn-sm me-2" target="_blank"><i
                    class="bi bi-speedometer2"></i> Balança</a>
            <a href="<?= BASE_URL ?>/cozinha" class="btn btn-danger btn-sm me-3" target="_blank"><i
                    class="bi bi-fire"></i> Cozinha</a>

            <span class="badge bg-success">Livre</span>
            <span class="badge bg-danger">Ocupada</span>
        </div>
    </div>

    <div class="row g-4">
        <?php foreach ($mesas as $mesa): ?>
            <?php
            // Define a cor e o texto baseado no status da mesa
            $status = $mesa['status'];
            $bgClass = 'livre';
            $borderClass = 'border-success';
            $textClass = 'text-success';
            $statusTexto = 'Livre';

            if ($status === 'ocupada') {
                $bgClass = 'ocupada';
                $borderClass = 'border-danger';
                $textClass = 'text-danger';
                $statusTexto = 'Ocupada';
            } elseif ($status === 'reservada') {
                $bgClass = 'reservada';
                $borderClass = 'border-warning';
                $textClass = 'text-warning text-dark';
                $statusTexto = 'Reservada';
            }
            ?>
            <div class="col-6 col-md-4 col-lg-3">
                <?php
                $statusMesa = $mesa['comanda_aberta_id'] ? 'ocupada' : $mesa['status'];
                $bgClass = $statusMesa === 'ocupada' ? 'ocupada' : ($statusMesa === 'reservada' ? 'reservada' : 'livre');
                $borderClass = $statusMesa === 'ocupada' ? 'border-danger' : ($statusMesa === 'reservada' ? 'border-warning' : 'border-success');
                ?>
                <div id="mesa-card-<?= $mesa['id'] ?>"
                    class="card shadow-sm h-100 mesa-card <?= $borderClass ?> <?= $bgClass ?>"
                    onclick="abrirComanda(<?= $mesa['id'] ?>, '<?= $mesa['numero'] ?>', <?= $mesa['comanda_aberta_id'] ? 'true' : 'false' ?>, '<?= $mesa['status'] ?>')"
                    style="cursor: pointer; transition: transform 0.2s; position: relative;">

                    <!-- Botão de Reserva -->
                    <?php if (!$mesa['comanda_aberta_id'] && $mesa['status'] !== 'ocupada' && $mesa['status'] !== 'inativa'): ?>
                        <button class="btn btn-sm btn-light shadow-sm btn-reserva-card"
                            style="position: absolute; top: 10px; right: 10px; z-index: 10;"
                            title="<?= $mesa['status'] === 'reservada' ? 'Cancelar Reserva' : 'Reservar Mesa' ?>"
                            onclick="alternarReserva(<?= $mesa['id'] ?>, event)">
                            <i
                                class="bi <?= $mesa['status'] === 'reservada' ? 'bi-x-circle text-danger' : 'bi-calendar-check text-warning' ?>"></i>
                        </button>
                    <?php endif; ?>

                    <div class="card-body text-center p-4">
                        <h1 class="display-4 fw-bold">
                            <?= $mesa['numero'] ?>
                        </h1>
                        <p class="text-muted mb-2"><i class="bi bi-people-fill"></i>
                            <?= $mesa['capacidade'] ?> lugares
                        </p>

                        <div class="conteudo-status">
                            <?php if ($mesa['comanda_aberta_id']): ?>
                                <h5 class="text-danger fw-bold mt-3">R$
                                    <?= number_format($mesa['total'], 2, ',', '.') ?>
                                </h5>
                                <small class="text-danger">Ocupada</small>
                            <?php else: ?>
                                <h5
                                    class="<?= $mesa['status'] === 'reservada' ? 'text-warning text-dark' : 'text-success' ?> fw-bold mt-3">
                                    <?= $mesa['status'] === 'reservada' ? 'Reservada' : 'Livre' ?>
                                </h5>
                                <small class="text-muted">
                                    <?= $mesa['status'] === 'reservada' ? 'Aguardando clientes' : 'Clique para abrir' ?>
                                </small>
                            <?php endif; ?>
                        </div>
                    </div>
                </div>
            </div>
        <?php endforeach; ?>
    </div>
</div>

<script>
    let caixaAbertoAtual = <?= $caixa_aberto ? 'true' : 'false' ?>;

    function atualizarStatusSalao() {
        fetch(`${BASE_URL}/mesas/statusJson`, {
                headers: {
                    'Accept': 'application/json'
                }
            })
            .then(res => res.json())
            .then(data => {
                if (!data || !data.mesas) return;

                // Atualiza alerta do caixa
                if (data.caixa_aberto !== caixaAbertoAtual) {
                    caixaAbertoAtual = data.caixa_aberto;
                    const alerta = document.getElementById('alerta-caixa');
                    if (alerta) alerta.classList.toggle('d-none', caixaAbertoAtual);

                    const btnCaixa = document.getElementById('btn-nav-caixa');
                    if (btnCaixa) {
                        btnCaixa.className = `btn btn-${caixaAbertoAtual ? 'danger' : 'success'} btn-sm fw-bold shadow-sm`;
                        btnCaixa.innerHTML = `<i class="bi bi-safe"></i> ${caixaAbertoAtual ? 'Fechar Caixa' : 'Abrir Caixa'}`;
                    }
                }

                // Atualiza cada mesa
                data.mesas.forEach(m => {
                    const card = document.getElementById(`mesa-card-${m.id}`);
                    if (!card) return;

                    const statusVisual = m.comanda_aberta_id ? 'ocupada' : m.status;

                    // Atualiza o clique no card
                    card.setAttribute('onclick', `abrirComanda(${m.id}, '${m.numero}', ${m.comanda_aberta_id ? 'true' : 'false'}, '${m.status}')`);

                    // Atualiza classes de cor
                    card.classList.remove('livre', 'ocupada', 'reservada', 'border-success', 'border-danger', 'border-warning');
                    if (statusVisual === 'ocupada') card.classList.add('ocupada', 'border-danger');
                    else if (statusVisual === 'reservada') card.classList.add('reservada', 'border-warning');
                    else card.classList.add('livre', 'border-success');

                    // Atualiza texto/valor central
                    const conteudo = card.querySelector('.conteudo-status');
                    if (conteudo) {
                        if (m.comanda_aberta_id) {
                            conteudo.innerHTML = `
                                <h5 class="text-danger fw-bold mt-3">R$ ${m.total}</h5>
                                <small class="text-danger">Ocupada</small>
                            `;
                        } else if (m.status === 'reservada') {
                            conteudo.innerHTML = `
                                <h5 class="text-warning text-dark fw-bold mt-3">Reservada</h5>
                                <small class="text-muted">Aguardando clientes</small>
                            `;
                        } else {
                            conteudo.innerHTML = `
                                <h5 class="text-success fw-bold mt-3">Livre</h5>
                                <small class="text-muted">Clique para abrir</small>
                            `;
                        }
                    }

                    // Atualiza a existência do botão de reserva
                    const btnExistente = card.querySelector('.btn-reserva-card');
                    const podeReservar = !m.comanda_aberta_id && m.status !== 'ocupada' && m.status !== 'inativa';

                    if (podeReservar) {
                        if (!btnExistente) {
                            const btn = document.createElement('button');
                            btn.className = 'btn btn-sm btn-light shadow-sm btn-reserva-card';
                            btn.style.cssText = 'position: absolute; top: 10px; right: 10px; z-index: 10;';
                            btn.onclick = function(e) {
                                alternarReserva(m.id, e);
                            };
                            card.appendChild(btn);
                        }
                        const btn = card.querySelector('.btn-reserva-card');
                        btn.title = m.status === 'reservada' ? 'Cancelar Reserva' : 'Reservar Mesa';
                        btn.innerHTML = `<i class="bi ${m.status === 'reservada' ? 'bi-x-circle text-danger' : 'bi-calendar-check text-warning'}"></i>`;
                    } else if (btnExistente) {
                        btnExistente.remove();
                    }
                });
            })
            .catch(() => {});
    }

    // Atualiza a cada 5 segundos
    setInterval(atualizarStatusSalao, 5000);
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>