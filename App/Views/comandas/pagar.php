<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<style>
    @media print {
        body * {
            visibility: hidden;
        }

        .accordion-body,
        .accordion-body * {
            visibility: visible;
        }

        .accordion-body {
            position: absolute;
            left: 0;
            top: 0;
            width: 100%;
        }

        .no-print {
            display: none !important;
        }
    }
</style>

<div class="row justify-content-center">
    <div class="col-md-8 col-lg-6">
        <div class="card shadow border-0 mt-4">
            <div class="card-header bg-dark text-white text-center py-3">
                <h4 class="mb-0 fw-bold"><i class="bi bi-cash-coin"></i> Pagamento - Mesa <?= $comanda['mesa_numero'] ?></h4>
                <small>Comanda #<?= $comanda['numero'] ?></small>
            </div>

            <!-- RESUMO DE CONSUMO -->
            <div class="card-body bg-light border-bottom py-2">
                <div class="accordion" id="accordionResumo">
                    <div class="accordion-item border-0">
                        <h2 class="accordion-header" id="headingResumo">
                            <button class="accordion-button collapsed fw-bold text-primary bg-light shadow-none px-0" type="button" data-bs-toggle="collapse" data-bs-target="#collapseResumo">
                                <i class="bi bi-receipt me-2"></i> Ver Detalhamento dos Itens (Consumo)
                            </button>
                        </h2>
                        <div id="collapseResumo" class="accordion-collapse collapse" data-bs-parent="#accordionResumo">
                            <div class="accordion-body px-0 pt-2 pb-0">
                                <table class="table table-sm table-striped mb-0" style="font-size: 0.85rem;">
                                    <thead>
                                        <tr>
                                            <th>Qtd</th>
                                            <th>Item</th>
                                            <th class="text-end">Total</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <?php foreach ($itens_consumo as $item): ?>
                                            <tr>
                                                <td><?= (float)$item['quantidade'] ?>x</td>
                                                <td><?= $item['nome_snapshot'] ?> <span class="badge bg-secondary" style="font-size:0.6rem;">Cartão <?= $item['identificador_comanda'] ?></span></td>
                                                <td class="text-end">R$ <?= number_format($item['total'], 2, ',', '.') ?></td>
                                            </tr>
                                        <?php endforeach; ?>
                                    </tbody>
                                </table>
                                <div class="text-end mt-2 no-print">
                                    <button onclick="window.print()" class="btn btn-sm btn-outline-dark"><i class="bi bi-printer"></i> Imprimir Cupom</button>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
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
                                <span>
                                    <i class="bi bi-check-circle-fill text-success"></i>
                                    <?= ucfirst($p['forma_pagamento']) ?>
                                    <?php if (!empty($p['autorizacao'])): ?>
                                        <span class="badge bg-secondary ms-1" style="font-size:0.65rem;">
                                            NSU <?= htmlspecialchars($p['autorizacao']) ?>
                                        </span>
                                    <?php endif; ?>
                                </span>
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
                        <!-- Adicione isso logo acima da "Forma de Pagamento" -->
                        <?php if (in_array($_SESSION['usuario_perfil'], ['admin', 'gerente', 'caixa'])): ?>
                            <div class="row mb-3">
                                <div class="col-12">
                                    <label class="form-label fw-bold text-danger"><i class="bi bi-tag-fill"></i> Desconto na Conta (R$)</label>
                                    <div class="input-group">
                                        <span class="input-group-text">R$</span>
                                        <input type="number" step="0.01" class="form-control" id="desconto-conta" value="<?= $comanda['desconto'] ?>" onchange="aplicarDesconto(<?= $comanda['id'] ?>)">
                                    </div>
                                    <small class="text-muted">Isso abaterá o valor total da conta.</small>
                                </div>
                            </div>
                        <?php endif; ?>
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

                    <!-- Campo de comprovante (aparece apenas para crédito/débito) -->
                    <div class="mb-3" id="div-autorizacao" style="display: none;">
                        <label class="form-label fw-bold text-primary" for="autorizacao">
                            <i class="bi bi-upc-scan"></i> Nº do Comprovante / Autorização (NSU)
                        </label>
                        <input type="text" class="form-control form-control-lg" id="autorizacao"
                            placeholder="Ex: 123456" maxlength="30" autocomplete="off">
                        <div class="form-text">
                            Informe o número do comprovante.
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
    const divAutorizacao = document.getElementById('div-autorizacao');
    const inputAutorizacao = document.getElementById('autorizacao');

    let cartaoSelecionado = 'TODOS';

    let valorAbatidoCalculado = 0;
    let valorRecebidoCalculado = 0;

    function toggleCampoAutorizacao() {
        const mostrar = (selectForma.value === 'credito' || selectForma.value === 'debito');
        divAutorizacao.style.display = mostrar ? 'block' : 'none';
        if (!mostrar) {
            inputAutorizacao.value = '';
        }
    }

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

    selectForma.addEventListener('change', toggleCampoAutorizacao);
    toggleCampoAutorizacao();

    function finalizarPagamento() {
        const comandaId = document.getElementById('comanda-id').value;
        const forma = selectForma.value;
        const autorizacao = inputAutorizacao.value.trim();

        if (valorAbatidoCalculado <= 0) {
            alert('O valor deve ser maior que zero.');
            return;
        }

        if ((forma === 'credito' || forma === 'debito') && !autorizacao) {
            alert('Informe o número do comprovante (NSU) para pagamentos em cartão.');
            inputAutorizacao.focus();
            return;
        }

        const btn = document.querySelector('button[onclick="finalizarPagamento()"]');
        btn.innerText = 'Processando...';
        btn.disabled = true;

        const dados = {
            comanda_id: comandaId,
            forma_pagamento: selectForma.value,
            valor: valorAbatidoCalculado,
            valor_recebido: valorRecebidoCalculado,
            cartao: cartaoSelecionado,
            autorizacao: autorizacao || null
        };

        fetch(`${BASE_URL}/api/registrarPagamento`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json'
                },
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

    function aplicarDesconto(comandaId) {
        let desconto = parseFloat(document.getElementById('desconto-conta').value) || 0;

        fetch(`${BASE_URL}/api/aplicarDesconto`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json'
                },
                body: JSON.stringify({
                    comanda_id: comandaId,
                    desconto: desconto
                })
            })
            .then(res => res.json())
            .then(data => {
                if (data.success) {
                    window.location.reload(); // Recarrega a tela para ver o novo total calculado pelo banco
                } else {
                    alert('Erro ao aplicar desconto: ' + data.erro);
                }
            });
    }
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>