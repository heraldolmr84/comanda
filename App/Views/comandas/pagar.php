<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="row justify-content-center">
    <div class="col-md-6">
        <div class="card shadow border-0 mt-4">
            <div class="card-header bg-dark text-white text-center py-3">
                <h4 class="mb-0">Pagamento - Mesa <?= $comanda['mesa_numero'] ?></h4>
                <small>Comanda #<?= $comanda['numero'] ?></small>
            </div>
            <div class="card-body text-center bg-light">
                <h5 class="text-muted mb-2">Total a Pagar</h5>
                <h1 class="display-3 fw-bold text-success mb-4" id="total-pagar">
                    R$ <?= number_format($comanda['total'], 2, ',', '.') ?>
                </h1>
                <input type="hidden" id="valor-total" value="<?= $comanda['total'] ?>">
                <input type="hidden" id="comanda-id" value="<?= $comanda['id'] ?>">
            </div>

            <div class="card-body">
                <form id="form-pagamento">
                    <div class="mb-3">
                        <label class="form-label fw-bold">Forma de Pagamento</label>
                        <select class="form-select form-select-lg" id="forma-pagamento" required>
                            <option value="dinheiro">Dinheiro</option>
                            <option value="pix">PIX</option>
                            <option value="credito">Cartão de Crédito</option>
                            <option value="debito">Cartão de Débito</option>
                        </select>
                    </div>

                    <div class="mb-3" id="div-troco" style="display: none;">
                        <label class="form-label fw-bold text-primary">Valor Recebido (R$)</label>
                        <input type="number" step="0.01" class="form-control form-control-lg" id="valor-recebido"
                            placeholder="Ex: 100.00">
                        <div class="mt-2 text-start">
                            <strong class="text-success">Troco: R$ <span id="troco">0,00</span></strong>
                        </div>
                    </div>

                    <button type="button" class="btn btn-success btn-lg w-100 fw-bold mt-3"
                        onclick="finalizarPagamento()">
                        Confirmar Pagamento
                    </button>
                    <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary w-100 mt-2">Cancelar</a>
                </form>
            </div>
        </div>
    </div>
</div>

<script>
    const total = parseFloat(document.getElementById('valor-total').value);
    const selectForma = document.getElementById('forma-pagamento');
    const divTroco = document.getElementById('div-troco');
    const inputRecebido = document.getElementById('valor-recebido');
    const spanTroco = document.getElementById('troco');

    // Mostra o campo de troco apenas se for dinheiro
    // Função que verifica a forma e mostra/esconde o troco
    function verificarFormaPagamento() {
        if (selectForma.value === 'dinheiro') {
            divTroco.style.display = 'block';
            // Se o campo estiver vazio, preenche com o valor total
            if (!inputRecebido.value) {
                inputRecebido.value = total.toFixed(2);
            }
            calcularTroco();
        } else {
            divTroco.style.display = 'none';
        }
    }

    // Escuta a mudança do select
    selectForma.addEventListener('change', verificarFormaPagamento);

    // Executa a função assim que a página carrega (resolve o bug do padrão)
    verificarFormaPagamento();

    // Calcula o troco em tempo real
    inputRecebido.addEventListener('input', calcularTroco);

    // Calcula o troco em tempo real
    inputRecebido.addEventListener('input', calcularTroco);

    function calcularTroco() {
        let recebido = parseFloat(inputRecebido.value) || 0;
        let troco = recebido - total;

        if (troco < 0) {
            spanTroco.innerText = "Falta R$ " + Math.abs(troco).toFixed(2).replace('.', ',');
            spanTroco.parentElement.className = "text-danger";
        } else {
            spanTroco.innerText = troco.toFixed(2).replace('.', ',');
            spanTroco.parentElement.className = "text-success";
        }
    }

    function finalizarPagamento() {

        if (total <= 0) {
            alert('Erro: Esta comanda não possui valor a ser pago.');
            return;
        }

        const btn = document.querySelector('button[onclick="finalizarPagamento()"]');
        btn.innerText = 'Processando...';
        btn.disabled = true;

        const dados = {
            comanda_id: document.getElementById('comanda-id').value,
            forma_pagamento: selectForma.value,
            valor: total,
            valor_recebido: selectForma.value === 'dinheiro' ? (parseFloat(inputRecebido.value) || total) : total
        };

        fetch(`${BASE_URL}/api/registrarPagamento`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(dados)
        })
            .then(res => res.json())
            .then(data => {
                if (data.success) {
                    alert('Pagamento registrado com sucesso! Mesa liberada.');
                    window.location.href = `${BASE_URL}/`; // Volta para a tela de mesas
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