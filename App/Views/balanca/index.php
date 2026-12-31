<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<div class="row justify-content-center mt-4">
    <div class="col-md-8 col-lg-6">
        <div class="card shadow border-0">
            <div class="card-header bg-dark text-white text-center py-3">
                <h3 class="mb-0 fw-bold"><i class="bi bi-speedometer2"></i> Balança / Buffet</h3>
            </div>

            <div class="card-body p-4 bg-light">

                <?php if (!$caixa_aberto): ?>
                    <div class="alert alert-danger fw-bold text-center">
                        <i class="bi bi-exclamation-octagon-fill"></i> O CAIXA ESTÁ FECHADO.<br>
                        <small class="fw-normal">Peça ao gerente para abrir o caixa antes de lançar itens na
                            balança.</small>
                    </div>
                <?php endif; ?>

                <form id="form-balanca" <?= !$caixa_aberto ? 'style="pointer-events:none; opacity:0.5;"' : '' ?>>
                    <div class="mb-4">
                        <label class="form-label fw-bold fs-5">2. Cartão de Consumo</label>
                        <input type="text" id="cartao-input"
                            class="form-control form-control-lg text-center fw-bold fs-3"
                            placeholder="Bipe ou digite o nº" autocomplete="off">
                    </div>

                    <div class="mb-4">
                        <label class="form-label fw-bold fs-5">3. Tipo de Alimento</label>
                        <select id="produto-select" class="form-select form-select-lg" required>
                            <option value="" data-preco="0">Selecione...</option>
                            <?php foreach ($produtos as $p): ?>
                                <option value="<?= $p['id'] ?>" data-preco="<?= $p['preco'] ?>">
                                    <?= $p['nome'] ?> (R$ <?= number_format($p['preco'], 2, ',', '.') ?>/kg)
                                </option>
                            <?php endforeach; ?>
                        </select>
                    </div>

                    <div class="mb-4">
                        <label class="form-label fw-bold fs-5">4. Peso (Kg)</label>
                        <input type="number" step="0.001" id="peso-input"
                            class="form-control form-control-lg text-center fw-bold fs-3" placeholder="0.000" required>
                    </div>

                    <div class="alert alert-success text-center py-3 mb-4">
                        <h5 class="mb-0">Total a cobrar:</h5>
                        <h2 class="fw-bold mb-0" id="total-display">R$ 0,00</h2>
                    </div>

                    <button type="submit" class="btn btn-success btn-lg w-100 fw-bold py-3">
                        <i class="bi bi-check-circle"></i> Lançar na Comanda
                    </button>
                </form>
            </div>
        </div>
    </div>
</div>

<script>
    const produtoSelect = document.getElementById('produto-select');
    const pesoInput = document.getElementById('peso-input');
    const totalDisplay = document.getElementById('total-display');
    const form = document.getElementById('form-balanca');

    // Calcula o total em tempo real
    function calcularTotal() {
        let preco = parseFloat(produtoSelect.options[produtoSelect.selectedIndex].dataset.preco) || 0;
        let peso = parseFloat(pesoInput.value) || 0;
        let total = preco * peso;

        totalDisplay.innerText = 'R$ ' + total.toFixed(2).replace('.', ',');
    }

    produtoSelect.addEventListener('change', calcularTotal);
    pesoInput.addEventListener('input', calcularTotal);

    // Envio via AJAX
    form.addEventListener('submit', function (e) {
        e.preventDefault(); // Impede recarregar a tela

        // Como agora não há mais mesa, usamos apenas o cartão
        const cartao = document.getElementById('cartao-input').value || '1';
        const produtoId = produtoSelect.value;
        const peso = pesoInput.value;

        if (!produtoId || !peso) {
            alert('Preencha o tipo de alimento e o peso!');
            return;
        }

        const btn = form.querySelector('button[type="submit"]');
        const textoOriginal = btn.innerHTML;
        btn.innerHTML = '<i class="bi bi-hourglass-split"></i> Lançando...';
        btn.disabled = true;

        fetch(`${BASE_URL}/api/lancarItemPeso`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                cartao: cartao,
                produto_id: produtoId,
                peso: peso
                // Retiramos o comanda_id daqui
            })
        })
            .then(res => res.json())
            .then(data => {
                if (data.success) {
                    alert('Item pesado e lançado com sucesso!');
                    // Limpa os campos para o próximo cliente
                    pesoInput.value = '';
                    document.getElementById('cartao-input').value = '';
                    calcularTotal();
                    // Foca no cartão novamente para o próximo
                    document.getElementById('cartao-input').focus();
                } else {
                    alert('Erro: ' + data.erro);
                }
            })
            .catch(err => {
                console.error(err);
                alert('Erro de comunicação com o servidor.');
            })
            .finally(() => {
                btn.innerHTML = textoOriginal;
                btn.disabled = false;
            });
    });
</script>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>