<script>
	import '#lib/styles/widget.scss';

	let wallMode = $state('rigid'); // 'rigid' (жёсткий сосуд) или 'piston' (подвижный поршень)
	let heated = $state(false); // false = исходное сжатое состояние, true = после перераспределения

	const palette = Array(
		'#ef4444',
		'#f59e0b',
		'#10b981',
		'#06b6d4',
		'#3b82f6',
		'#8b5cf6',
		'#ec4899',
		'#f97316',
		'#14b8a6',
		'#6366f1',
		'#84cc16'
	);

	// Текущая ширина стакана в клетках:
	// В жёстком стакане всегда 10. С поршнем при переходе к равновесию стенка отодвигается на 14!
	const cupCols = $derived(wallMode === 'piston' && heated ? 14 : 10);

	// Укладка доминошек и квадратиков для ширины 10 (плотно, 20 клеток)
	const blocksWidth10 = Array(
		{ x: 0, y: 0, w: 1, h: 2, j: 2, c: 0 },
		{ x: 1, y: 0, w: 2, h: 1, j: 2, c: 1 },
		{ x: 1, y: 1, w: 2, h: 1, j: 2, c: 2 },
		{ x: 3, y: 0, w: 1, h: 1, j: 1, c: 9 },
		{ x: 3, y: 1, w: 2, h: 1, j: 2, c: 3 },
		{ x: 4, y: 0, w: 2, h: 1, j: 2, c: 4 },
		{ x: 5, y: 1, w: 2, h: 1, j: 2, c: 5 },
		{ x: 6, y: 0, w: 1, h: 1, j: 1, c: 10 },
		{ x: 7, y: 0, w: 1, h: 2, j: 2, c: 6 },
		{ x: 8, y: 0, w: 1, h: 2, j: 2, c: 7 },
		{ x: 9, y: 0, w: 1, h: 2, j: 2, c: 8 }
	);

	// Укладка тех же фигурок, когда поршень отодвинулся до 14 клеток (появились пустые клетки-пустоты!)
	// Обратите внимание: суммарная площадь фигурок чуть уменьшилась (часть энергии ушла на сдвиг поршня)
	// или те же частицы разлетелись по большему объёму 14x2 = 28 клеток!
	const blocksWidth14 = Array(
		{ x: 0, y: 0, w: 1, h: 2, j: 2, c: 0 },
		{ x: 2, y: 1, w: 2, h: 1, j: 2, c: 1 },
		{ x: 2, y: 0, w: 1, h: 1, j: 1, c: 2 },
		{ x: 4, y: 0, w: 1, h: 1, j: 1, c: 9 },
		{ x: 5, y: 1, w: 2, h: 1, j: 2, c: 3 },
		{ x: 6, y: 0, w: 2, h: 1, j: 2, c: 4 },
		{ x: 8, y: 1, w: 1, h: 1, j: 1, c: 5 },
		{ x: 9, y: 0, w: 1, h: 1, j: 1, c: 10 },
		{ x: 10, y: 0, w: 1, h: 2, j: 2, c: 6 },
		{ x: 12, y: 1, w: 2, h: 1, j: 2, c: 7 },
		{ x: 13, y: 0, w: 1, h: 1, j: 1, c: 8 }
	);

	// Исходные фигурки (до обмена): 10-клеточная полоса + 10 квадратиков
	const blocksInit = Array(
		{ x: 0, y: 1, w: 10, h: 1, j: 10, c: 0 },
		{ x: 0, y: 0, w: 1, h: 1, j: 1, c: 4 },
		{ x: 1, y: 0, w: 1, h: 1, j: 1, c: 4 },
		{ x: 2, y: 0, w: 1, h: 1, j: 1, c: 4 },
		{ x: 3, y: 0, w: 1, h: 1, j: 1, c: 4 },
		{ x: 4, y: 0, w: 1, h: 1, j: 1, c: 4 },
		{ x: 5, y: 0, w: 1, h: 1, j: 1, c: 4 },
		{ x: 6, y: 0, w: 1, h: 1, j: 1, c: 4 },
		{ x: 7, y: 0, w: 1, h: 1, j: 1, c: 4 },
		{ x: 8, y: 0, w: 1, h: 1, j: 1, c: 4 },
		{ x: 9, y: 0, w: 1, h: 1, j: 1, c: 4 }
	);

	const activeList = $derived.by(() => {
		if (!heated) return blocksInit;
		return wallMode === 'piston' ? blocksWidth14 : blocksWidth10;
	});

	const cellSz = 22;
	const baseX = 32;
	const baseY = 76;

	const maxGridCols = Array(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14);
	const gridRows = Array(0, 1, 2);

	const wallX = $derived(baseX + cupCols * cellSz);
	const totalEnergy = $derived(wallMode === 'piston' && heated ? 16 : 20);
	const workDone = $derived(wallMode === 'piston' && heated ? 4 : 0);

	function chooseRigid() {
		wallMode = 'rigid';
	}

	function choosePiston() {
		wallMode = 'piston';
	}

	function toggleStep() {
		heated = !heated;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={wallMode === 'rigid'}
				onclick={chooseRigid}
			>
				🔒 Жёсткая стенка (V = const)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={wallMode === 'piston'}
				onclick={choosePiston}
			>
				 Подвижный поршень
			</button>
		</div>

		<div class="z-widget-group">
			<button type="button" class="z-widget-btn play-btn" onclick={toggleStep}>
				{heated ? '↺ Вернуть градиент' : '▶ Выровнять энергии'}
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 225"
			aria-label="Сравнение изохорного стакана и стакана с подвижным поршнем"
		>
			<text
				x="290"
				y="19"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				Откуда берётся объём: жёсткий стакан против подвижного поршня
			</text>

			<!-- Фоновая сетка стакана -->
			{#each gridRows as r}
				{#each maxGridCols as c}
					{#if c < cupCols}
						<rect
							x={baseX + c * cellSz}
							y={baseY - cellSz + r * cellSz}
							width={cellSz}
							height={cellSz}
							fill="none"
							stroke="var(--w-border-control)"
							stroke-width="0.6"
							opacity="0.45"
						/>
					{/if}
				{/each}
			{/each}

			<!-- Левая стенка и дно стакана -->
			<path
				d="M {baseX} {baseY - cellSz - 4} L {baseX} {baseY + 2 * cellSz} L {wallX} {baseY + 2 * cellSz}"
				fill="none"
				stroke="var(--w-text-main)"
				stroke-width="2.5"
				stroke-linecap="round"
			/>

			<!-- Правая стенка (жёсткая или поршень со штоком) -->
			<line
				x1={wallX}
				y1={baseY - cellSz - 4}
				x2={wallX}
				y2={baseY + 2 * cellSz}
				stroke={wallMode === 'piston' ? 'var(--w-accent)' : 'var(--w-text-main)'}
				stroke-width={wallMode === 'piston' ? '4' : '2.5'}
			/>

			{#if wallMode === 'piston'}
				<!-- Шток поршня -->
				<rect
					x={wallX + 2}
					y={baseY + cellSz - 5}
					width="36"
					height="10"
					rx="2"
					fill="var(--w-accent)"
					opacity="0.85"
				/>
				<text
					x={wallX + 20}
					y={baseY + cellSz - 10}
					text-anchor="middle"
					fill="var(--w-accent)"
					font-size="7.8"
					font-weight="700"
				>
					поршень
				</text>
			{/if}

			<!-- Фигурки энергии -->
			{#each activeList as b}
				<rect
					x={baseX + b.x * cellSz + 1.5}
					y={baseY + b.y * cellSz + 1.5}
					width={b.w * cellSz - 3}
					height={b.h * cellSz - 3}
					rx="3"
					fill={palette.at(b.c)}
					stroke="rgba(255,255,255,0.45)"
					stroke-width="1"
				/>
				<text
					x={baseX + b.x * cellSz + (b.w * cellSz) / 2}
					y={baseY + b.y * cellSz + (b.h * cellSz) / 2 + 3}
					text-anchor="middle"
					fill="#ffffff"
					font-size="8"
					font-weight="700"
				>
					{b.j}
				</text>
			{/each}

			<!-- Подпись ширины стакана (объёма) -->
			<text
				x={baseX + (cupCols * cellSz) / 2}
				y={baseY + 2 * cellSz + 16}
				text-anchor="middle"
				fill="var(--w-accent-cold)"
				font-size="8.5"
				font-weight="700"
			>
				Объём стакана: {cupCols} × 2 = {cupCols * 2} клеток
			</text>

			<!-- === ПРАВАЯ ПАНЕЛЬ: СВОДКА ЗАКОНА СОХРАНЕНИЯ === -->
			<rect
				x="398"
				y="34"
				width="166"
				height="112"
				rx="6"
				fill="var(--w-bg-card)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<text x="481" y="52" text-anchor="middle" fill="var(--w-text-main)" font-size="8.6" font-weight="700">
				Баланс энергии (Q = ΔU + A)
			</text>

			<text x="410" y="72" fill="var(--w-text-muted)" font-size="8">
				Внутренняя энергия U:
			</text>
			<text x="552" y="72" text-anchor="end" fill="var(--w-accent-ok)" font-size="8.5" font-weight="700">
				{totalEnergy} Дж
			</text>

			<text x="410" y="92" fill="var(--w-text-muted)" font-size="8">
				Работа на сдвиг поршня A:
			</text>
			<text x="552" y="92" text-anchor="end" fill="var(--w-accent)" font-size="8.5" font-weight="700">
				{workDone} Дж
			</text>

			<text x="410" y="112" fill="var(--w-text-muted)" font-size="8">
				Объём сосуда V:
			</text>
			<text x="552" y="112" text-anchor="end" fill="var(--w-accent-cold)" font-size="8.5" font-weight="700">
				{cupCols * 2} кл. {workDone > 0 ? '(+40%)' : '(const)'}
			</text>

			<text x="481" y="135" text-anchor="middle" fill="var(--w-text-dim)" font-size="7.5">
				{wallMode === 'rigid'
					? 'Стенка заперта: работа A = 0'
					: heated
						? 'Часть энергии ушла на работу!'
						: 'Нажмите «Выровнять энергии»'}
			</text>

			<!-- Нижняя подсказка -->
			<text x="290" y="188" text-anchor="middle" fill="var(--w-text-dim)" font-size="8">
				Объём увеличивается только тогда, когда стенка способна двигаться — и за это приходится платить частью внутренней энергии
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Разница двух режимов:</b> в жёстком стакане все <b>20 Дж</b> остаются внутри (работа $A = 0$). Если же заменить стенку на подвижный поршень, то при разлёте частиц поршень сдвинется вправо — объём вырастет с <b>20</b> до <b>28 клеток</b>, но за это «расширение» система заплатит <b>4 джоулями</b> своей внутренней энергии.
		</div>
	</div>
</div>
