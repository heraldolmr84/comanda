<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="row justify-content-center">
    <div class="col-md-8 col-lg-6">
        <div class="card shadow border-0 mt-4">
            <div class="card-header bg-dark text-white text-center py-3">
                <h4 class="mb-0">Pagamento - Mesa <?= $comanda['mesa_numero'] ?></h4>
                <small>Comanda #<?= $comanda['numero'] ?></small>
            </div>

            <!-- DESTAQUE DO TOTAL DA CONTA -->
            <div class="card-body text-center bg-light border-bottom py-4">
                <h5 class="text-muted mb-1">Total Geral da Conta</h5>
                <h2 class="display-5 fw-bold mb-3 text-primary">R$ <?= number_format($comanda['total'], 2, ',', '.') ?>
                </h2>

                <div class="d-flex justify-content-between text-muted px-5">
                    <span>Já Pago: <br><strong class="text-success fs-5">R$
                            <?= number_format($total_pago, 2, ',', '.') ?></strong></span>
                    <span>Saldo Restante: <br><strong class="text-danger fs-5">R$
                            <?= number_format($valor_restante, 2, ',', '.') ?></strong></span>
                </div>
            </div>

            <!-- AVISO DE ITENS PENDENTES -->
            <?php if (isset($tem_itens_pendentes) && $tem_itens_pendentes): ?>
                <div class="alert alert-warning mx-3 mt-3 mb-0">
                    <i class="bi bi-exclamation-triangle-fill"></i> <strong>Atenção:</strong> Existem itens em preparo na
                    cozinha/bar.
                </div>
            <?php endif; ?>

            <!-- HISTÓRICO DE PAGAMENTOS -->
            <?php if (count($pagamentos) > 0): ?>
                <div class="card-body p-0 bg-light border-bottom">
                    <ul class="list-group list-group-flush">
                        <?php foreach ($pagamentos as $p): ?>
                            <li class="list-group-item d-flex justify-content-between align-items-center bg-transparent small">
                                <span><i class="bi bi-check-circle-fill text-success"></i> <?= ucfirst($p['forma_pagamento']) ?>
                                    (Cartão <?= $p['identificador_comanda'] ?>)</span>
                                <span class="fw-bold">R$ <?= number_format($p['valor'], 2, ',', '.') ?></span>
                            </li>
                        <?php endforeach; ?>
                    </ul>
                </div>
            <?php endif; ?>

            <div class="card-body bg-light border-bottom">
                <div class="d-flex justify-content-between mb-1">
                    <span>Subtotal dos Itens:</span>
                    <span>R$
                        <?= number_format($comanda['subtotal'], 2, ',', '.') ?>
                    </span>
                </div>
                <div class="d-flex justify-content-between mb-1">
                    <span>Taxa de Serviço (10%):</span>
                    <div>
                        <span class="me-3">R$
                            <?= number_format($comanda['taxa_servico'], 2, ',', '.') ?>
                        </span>
                        <?php if ($comanda['taxa_servico'] > 0): ?>
                            <a href="<?= BASE_URL ?>/comandas/removerTaxa/<?= $comanda['id'] ?>"
                                class="text-danger small text-decoration-none">Remover</a>
                        <?php endif; ?>
                    </div>
                </div>
                <?php if ($comanda['couvert_artistico'] > 0): ?>
                    <div class="d-flex justify-content-between mb-1">
                        <span>Cover Artístico:</span>
                        <div>
                            <span class="me-3">R$
                                <?= number_format($comanda['couvert_artistico'], 2, ',', '.') ?>
                            </span>
                            <a href="<?= BASE_URL ?>/comandas/removerCover/<?= $comanda['id'] ?>"
                                class="text-danger small text-decoration-none">Remover</a>
                        </div>
                    </div>
                <?php endif; ?>
                <hr>
                <div class="d-flex justify-content-between fw-bold fs-4">
                    <span>Total:</span>
                    <span class="text-primary">R$
                        <?= number_format($comanda['total'], 2, ',', '.') ?>
                    </span>
                </div>
            </div>

            <!-- SELEÇÃO DE CARTÕES -->
            <div class="card-body bg-light border-bottom">
                <h6 class="fw-bold mb-3">Selecione o cartão para pagar:</h6>
                <div class="d-flex flex-wrap gap-2">
                    <?php if (empty($cartoes_abertos)): ?>
                        <span class="text-muted">Todos os cartões já estão pagos.</span>
                    <?php endif; ?>

                    <?php foreach ($cartoes_abertos as $cf): ?>
                        <button class="btn btn-outline-primary btn-lg"
                            onclick="selecionarCartao('<?= $cf['identificador'] ?>', <?= $cf['saldo'] ?>)">
                            Cartão <?= $cf['identificador'] ?><br>
                            <small>Falta R$ <?= number_format($cf['saldo'], 2, ',', '.') ?></small>
                        </button>
                    <?php endforeach; ?>

                    <?php if ($valor_restante > 0): ?>
                        <button class="btn btn-outline-success btn-lg" onclick="selecionarTudo(<?= $valor_restante ?>)">
                            Pagar Tudo<br><small>R$ <?= number_format($valor_restante, 2, ',', '.') ?></small>
                        </button>
                    <?php endif; ?>
                </div>
            </div>

            <!-- FORMULÁRIO DE PAGAMENTO -->
            <div class="card-body">
                <form id="form-pagamento">
                    <input type="hidden" id="falta-original" value="<?= $valor_restante ?>">
                    <input type="hidden" id="comanda-id" value="<?= $comanda['id'] ?>">

                    <div class="mb-3">
                        <label class="form-label fw-bold">Forma de Pagamento</label>
                        <select class="form-select form-select-lg" id="forma-pagamento" required onchange="calcular()">
                            <option value="dinheiro">Dinheiro</option>
                            <option value="pix">PIX</option>
                            <option value="credito">Cartão de Crédito</option>
                            <option value="debito">Cartão de Débito</option>
                        </select>
                    </div>

                    <div class="mb-3">
                        <label class="form-label fw-bold text-primary" id="label-valor">Valor Recebido (R$)</label>
                        <input type="number" step="0.01" class="form-control form-control-lg" id="valor-entrada"
                            value="<?= number_format($valor_restante, 2, '.', '') ?>" required oninput="calcular()">
                        <div class="form-text text-end">
                            <a href="#"
                                onclick="document.getElementById('valor-entrada').value = '<?= number_format($valor_restante, 2, '.', '') ?>'; calcular(); return false;">Pagar
                                Saldo Total</a>
                        </div>
                    </div>

                    <!-- Resumo de Abatimento e Troco -->
                    <div class="mb-4 p-3 bg-light border rounded">
                        <div class="d-flex justify-content-between mb-1">
                            <span class="text-muted">Valor abatido da conta:</span>
                            <strong id="resumo-abatido" class="text-success">R$ 0,00</strong>
                        </div>
                        <div class="d-flex justify-content-between">
                            <span class="text-muted">Troco:</span>
                            <strong id="resumo-troco" class="text-primary">R$ 0,00</strong>
                        </div>
                    </div>

                    <button type="button" class="btn btn-success btn-lg w-100 fw-bold" onclick="finalizarPagamento()">
                        Confirmar Pagamento
                    </button>
                    <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary w-100 mt-2">Voltar ao Salão</a>
                </form>
            </div>
        </div>
    </div>
</div>

<script>
    const selectForma = document.getElementById('forma-pagamento');
    const inputEntrada = document.getElementById('valor-entrada');
    const labelValor = document.getElementById('label-valor');
    const resumoAbatido = document.getElementById('resumo-abatido');
    const resumoTroco = document.getElementById('resumo-troco');
    let cartaoSelecionado = 'TODOS';

    let valorAbatidoCalculado = 0;
    let valorRecebidoCalculado = 0;

    function selecionarCartao(cartao, valor) {
        cartaoSelecionado = cartao;
        document.getElementById('valor-entrada').value = valor;
        document.getElementById('falta-original').value = valor;
        calcular();
    }

    function selecionarTudo(valor) {
        cartaoSelecionado = 'TODOS';
        document.getElementById('valor-entrada').value = valor;
        document.getElementById('falta-original').value = valor;
        calcular();
    }

    function calcular() {
        let entrada = parseFloat(inputEntrada.value) || 0;
        let falta = parseFloat(document.getElementById('falta-original').value) || 0;
        let forma = selectForma.value;

        let abatido = 0;
        let troco = 0;

        if (forma === 'dinheiro') {
            labelValor.innerText = "Valor Recebido (R$)";
            if (entrada > falta) {
                abatido = falta;
                troco = entrada - falta;
            } else {
                abatido = entrada;
                troco = 0;
            }
            valorRecebidoCalculado = entrada;
        } else {
            labelValor.innerText = "Valor a Pagar (R$)";
            abatido = (entrada > falta) ? falta : entrada;
            troco = 0;
            valorRecebidoCalculado = abatido;
        }

        valorAbatidoCalculado = abatido;

        resumoAbatido.innerText = "R$ " + abatido.toFixed(2).replace('.', ',');
        resumoTroco.innerText = "R$ " + troco.toFixed(2).replace('.', ',');
    }

    calcular(); // Calcula ao abrir

    function finalizarPagamento() {
        const comandaId = document.getElementById('comanda-id').value;

        if (valorAbatidoCalculado <= 0) {
            alert('O valor deve ser maior que zero.'); return;
        }

        const btn = document.querySelector('button[onclick="finalizarPagamento()"]');
        btn.innerText = 'Processando...';
        btn.disabled = true;

        const dados = {
            comanda_id: comandaId,
            forma_pagamento: selectForma.value,
            valor: valorAbatidoCalculado,
            valor_recebido: valorRecebidoCalculado,
            cartao: cartaoSelecionado
        };

        fetch(`${BASE_URL}/api/registrarPagamento`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(dados)
        })
            .then(res => res.json())
            .then(data => {
                if (data.success) {
                    if (data.fechada) {
                        alert('Pagamento total concluído! Mesa liberada.');
                        window.location.href = `${BASE_URL}/`;
                    } else {
                        alert('Pagamento registrado com sucesso!');
                        window.location.reload();
                    }
                } else {
                    alert('Erro: ' + data.erro);
                    btn.innerText = 'Confirmar Pagamento';
                    btn.disabled = false;
                }
            })
            .catch(err => {
                alert('Erro de comunicação.');
                btn.innerText = 'Confirmar Pagamento';
                btn.disabled = false;
            });
    }
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>