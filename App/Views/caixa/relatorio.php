<?php require_once __DIR__ . '/../layouts/header.php'; ?>

<style>
    /* Estilos para a tela */
    .relatorio-container {
        max-width: 800px;
        margin: 0 auto;
        background: white;
        padding: 30px;
        border-radius: 8px;
        box-shadow: 0 0 15px rgba(0, 0, 0, 0.1);
    }

    /* Estilos para a impressão */
    @media print {
        body {
            background: white !important;
            margin: 0;
            padding: 0;
        }

        .navbar,
        .btn-imprimir,
        .btn-voltar,
        .no-print {
            display: none !important;
        }

        .relatorio-container {
            box-shadow: none;
            max-width: 100%;
            padding: 0;
            margin: 0;
        }

        .table {
            font-size: 12px;
        }
    }
</style>

<div class="container mt-4">
    <div class="relatorio-container">

        <!-- Botões de Ação -->
        <!-- Botões de Ação -->
        <div class="d-flex justify-content-between mb-4 no-print">
            <div>
                <a href="<?= BASE_URL ?>/caixa" class="btn btn-outline-dark"><i class="bi bi-safe"></i> Controle de
                    Caixa</a>
                <a href="<?= BASE_URL ?>/" class="btn btn-outline-secondary"><i class="bi bi-arrow-left"></i> Voltar ao
                    Salão</a>
            </div>
            <div>
                <?php if ($sessao['status'] === 'fechado' && !$outro_caixa_aberto && in_array($_SESSION['usuario_perfil'], ['admin', 'gerente'])): ?>
                    <form action="<?= BASE_URL ?>/caixa/reabrir/<?= $sessao['id'] ?>" method="POST" class="d-inline"
                        onsubmit="return confirm('Reabrir o caixa #<?= $sessao['id'] ?> para ajustes?');">
                        <button type="submit" class="btn btn-warning fw-bold"><i class="bi bi-arrow-counterclockwise"></i>
                            Reabrir Caixa para Ajustes</button>
                    </form>
                <?php endif; ?>
                <button onclick="window.print()" class="btn btn-primary btn-imprimir fw-bold"><i
                        class="bi bi-printer"></i> Imprimir Relatório</button>
            </div>
        </div>

        <!-- Cabeçalho do Relatório -->
        <div class="text-center mb-4 border-bottom pb-3">
            <h2 class="fw-bold">FECHAMENTO DE CAIXA</h2>
            <h5>Meu Restaurante</h5>
            <p class="mb-0 text-muted">
                Sessão #<?= $sessao['id'] ?><br>
                Abertura: <?= date('d/m/Y H:i', strtotime($sessao['data_abertura'])) ?> <br>
                Fechamento: <?= date('d/m/Y H:i', strtotime($sessao['data_fechamento'])) ?>
            </p>
        </div>

        <!-- Resumo Financeiro -->
        <div class="row mb-4">
            <div class="col-6">
                <p class="mb-1">Total de Comandas Fechadas: <strong><?= $resumo['qtd_comandas'] ?? 0 ?></strong></p>
                <p class="mb-1">Subtotal dos Itens: <strong>R$
                        <?= number_format($resumo['total_subtotal'] ?? 0, 2, ',', '.') ?></strong></p>
                <p class="mb-1">Total de Descontos: <strong class="text-danger">- R$
                        <?= number_format($resumo['total_desconto'] ?? 0, 2, ',', '.') ?></strong></p>
                <p class="mb-1">Taxa de Serviço (10%): <strong>R$
                        <?= number_format($resumo['total_taxa'] ?? 0, 2, ',', '.') ?></strong></p>
                <p class="mb-1">Cover Artístico: <strong>R$
                        <?= number_format($resumo['total_cover'] ?? 0, 2, ',', '.') ?></strong></p>
            </div>
            <div class="col-6 text-end">
                <h5 class="text-muted mb-1">FATURAMENTO TOTAL</h5>
                <h1 class="text-success fw-bold">R$ <?= number_format($resumo['total_geral'] ?? 0, 2, ',', '.') ?></h1>
            </div>
        </div>

        <!-- Faturamento por Forma de Pagamento -->
        <div class="mb-4">
            <h5 class="border-bottom pb-2">Recebimentos por Forma de Pagamento</h5>
            <table class="table table-sm table-bordered">
                <thead class="table-light">
                    <tr>
                        <th>Forma de Pagamento</th>
                        <th class="text-end">Total Recebido</th>
                    </tr>
                </thead>
                <tbody>
                    <?php
                    $total_recebido = 0;
                    foreach ($pagamentos as $forma => $valor):
                        $total_recebido += $valor;
                    ?>
                        <tr>
                            <td class="text-uppercase"><?= $forma ?></td>
                            <td class="text-end fw-bold">R$ <?= number_format($valor, 2, ',', '.') ?></td>
                        </tr>
                    <?php endforeach; ?>
                    <tr class="table-dark fw-bold">
                        <td>TOTAL RECEBIDO</td>
                        <td class="text-end">R$ <?= number_format($total_recebido, 2, ',', '.') ?></td>
                    </tr>
                </tbody>
            </table>
        </div>

        <!-- Conferência de Comprovantes de Cartão -->
        <?php if (!empty($pagamentos_cartao)): ?>
            <div class="mb-4">
                <h5 class="border-bottom pb-2">
                    Conferência de Comprovantes de Cartão
                    <small class="text-muted fw-normal" style="font-size:0.8rem;">(NSU / autorização)</small>
                </h5>
                <table class="table table-sm table-bordered">
                    <thead class="table-light">
                        <tr>
                            <th>Hora</th>
                            <th>Comanda / Mesa</th>
                            <th>Forma</th>
                            <th>Comprovante / NSU</th>
                            <th>Operador</th>
                            <th class="text-end">Valor</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php $total_cartao_conf = 0; ?>
                        <?php foreach ($pagamentos_cartao as $pc): ?>
                            <?php $total_cartao_conf += (float)$pc['valor']; ?>
                            <tr>
                                <td><?= date('H:i', strtotime($pc['criado_em'])) ?></td>
                                <td>
                                    #<?= $pc['comanda_numero'] ?>
                                    <?= $pc['mesa_numero'] ? ' — Mesa ' . $pc['mesa_numero'] : '' ?>
                                </td>
                                <td class="text-uppercase"><?= $pc['forma_pagamento'] ?></td>
                                <td class="fw-bold"><?= htmlspecialchars($pc['autorizacao'] ?? '—') ?></td>
                                <td><?= htmlspecialchars($pc['operador_nome'] ?? '—') ?></td>
                                <td class="text-end fw-bold">R$ <?= number_format((float)$pc['valor'], 2, ',', '.') ?></td>
                            </tr>
                        <?php endforeach; ?>
                        <tr class="table-dark fw-bold">
                            <td colspan="5">TOTAL EM CARTÃO</td>
                            <td class="text-end">R$ <?= number_format($total_cartao_conf, 2, ',', '.') ?></td>
                        </tr>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>

        <!-- Itens Vendidos -->
        <div>
            <h5 class="border-bottom pb-2">Lista de Produtos Vendidos</h5>
            <table class="table table-sm table-striped">
                <thead class="table-light">
                    <tr>
                        <th>Produto</th>
                        <th class="text-center">Qtd</th>
                        <th class="text-end">Total (R$)</th>
                    </tr>
                </thead>
                <tbody>
                    <?php foreach ($itens_vendidos as $item): ?>
                        <tr>
                            <td><?= $item['nome_snapshot'] ?></td>
                            <td class="text-center"><?= (float) $item['qtd'] ?></td>
                            <td class="text-end">R$ <?= number_format($item['total'], 2, ',', '.') ?></td>
                        </tr>
                    <?php endforeach; ?>
                </tbody>
            </table>
        </div>

        <div class="text-center mt-5 text-muted small">
            <p>Relatório gerado pelo sistema Comanda Digital.</p>
        </div>

    </div>
</div>

<?php require_once __DIR__ . '/../layouts/footer.php'; ?>