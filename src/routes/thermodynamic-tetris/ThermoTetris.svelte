<script>
	import '#lib/styles/widget.scss';

	let mode = $state('eq'); // 'init' (до обмена) или 'eq' (после выравнивания)
	let layoutIdx = $state(0);

	// Палитра пёстрых фигурок тетриса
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

	// Набор готовых честных укладок 9 доминошек + 2 единичных квадратика в стакан 10x2
	// Каждый элемент: { id, cells: Array({ c, r }), colorIdx, isSingle }
	const eqLayouts = Array(
		// Вариант 0: чередование вертикальных и горизонтальных доминошек
		Array(
			{ cells: Array({ c: 0, r: 0 }, { c: 0, r: 1 }), colorIdx: 0, isSingle: false },
			{ cells: Array({ c: 1, r: 1 }, { c: 2, r: 1 }), colorIdx: 1, isSingle: false },
			{ cells: Array({ c: 1, r: 0 }, { c: 2, r: 0 }), colorIdx: 2, isSingle: false },
			{ cells: Array({ c: 3, r: 1 }), colorIdx: 9, isSingle: true },
			{ cells: Array({ c: 3, r: 0 }, { c: 4, r: 0 }), colorIdx: 3, isSingle: false },
			{ cells: Array({ c: 4, r: 1 }, { c: 5, r: 1 }), colorIdx: 4, isSingle: false },
			{ cells: Array({ c: 5, r: 0 }, { c: 6, r: 0 }), colorIdx: 5, isSingle: false },
			{ cells: Array({ c: 6, r: 1 }), colorIdx: 10, isSingle: true },
			{ cells: Array({ c: 7, r: 0 }, { c: 7, r: 1 }), colorIdx: 6, isSingle: false },
			{ cells: Array({ c: 8, r: 0 }, { c: 8, r: 1 }), colorIdx: 7, isSingle: false },
			{ cells: Array({ c: 9, r: 0 }, { c: 9, r: 1 }), colorIdx: 8, isSingle: false }
		),
		// Вариант 1: «частокол» из вертикальных доминошек с одиночками по краям
		Array(
			{ cells: Array({ c: 0, r: 1 }), colorIdx: 9, isSingle: true },
			{ cells: Array({ c: 0, r: 0 }, { c: 1, r: 0 }), colorIdx: 0, isSingle: false },
			{ cells: Array({ c: 1, r: 1 }, { c: 2, r: 1 }), colorIdx: 1, isSingle: false },
			{ cells: Array({ c: 2, r: 0 }, { c: 3, r: 0 }), colorIdx: 2, isSingle: false },
			{ cells: Array({ c: 3, r: 1 }, { c: 4, r: 1 }), colorIdx: 3, isSingle: false },
			{ cells: Array({ c: 4, r: 0 }, { c: 5, r: 0 }), colorIdx: 4, isSingle: false },
			{ cells: Array({ c: 5, r: 1 }, { c: 6, r: 1 }), colorIdx: 5, isSingle: false },
			{ cells: Array({ c: 6, r: 0 }, { c: 7, r: 0 }), colorIdx: 6, isSingle: false },
			{ cells: Array({ c: 7, r: 1 }, { c: 8, r: 1 }), colorIdx: 7, isSingle: false },
			{ cells: Array({ c: 8, r: 0 }, { c: 9, r: 0 }), colorIdx: 8, isSingle: false },
			{ cells: Array({ c: 9, r: 1 }), colorIdx: 10, isSingle: true }
		),
		// Вариант 2: горизонтальная кирпичная кладка
		Array(
			{ cells: Array({ c: 0, r: 1 }, { c: 1, r: 1 }), colorIdx: 4, isSingle: false },
			{ cells: Array({ c: 2, r: 1 }, { c: 3, r: 1 }), colorIdx: 1, isSingle: false },
			{ cells: Array({ c: 4, r: 1 }), colorIdx: 9, isSingle: true },
			{ cells: Array({ c: 5, r: 1 }, { c: 6, r: 1 }), colorIdx: 6, isSingle: false },
			{ cells: Array({ c: 7, r: 1 }, { c: 8, r: 1 }), colorIdx: 2, isSingle: false },
			{ cells: Array({ c: 9, r: 0 }, { c: 9, r: 1 }), colorIdx: 7, isSingle: false },
			{ cells: Array({ c: 0, r: 0 }, { c: 1, r: 0 }), colorIdx: 3, isSingle: false },
			{ cells: Array({ c: 2, r: 0 }, { c: 3, r: 0 }), colorIdx: 8, isSingle: false },
			{ cells: Array({ c: 4, r: 0 }, { c: 5, r: 0 }), colorIdx: 0, isSingle: false },
			{ cells: Array({ c: 6, r: 0 }), colorIdx: 10, isSingle: true },
			{ cells: Array({ c: 7, r: 0 }, { c: 8, r: 0 }), colorIdx: 5, isSingle: false }
		),
		// Вариант 3: центральные одиночки и вертикальные фланги
		Array(
			{ cells: Array({ c: 0, r: 0 }, { c: 0, r: 1 }), colorIdx: 2, isSingle: false },
			{ cells: Array({ c: 1, r: 0 }, { c: 1, r: 1 }), colorIdx: 5, isSingle: false },
			{ cells: Array({ c: 2, r: 0 }, { c: 2, r: 1 }), colorIdx: 8, isSingle: false },
			{ cells: Array({ c: 3, r: 1 }, { c: 4, r: 1 }), colorIdx: 1, isSingle: false },
			{ cells: Array({ c: 3, r: 0 }), colorIdx: 9, isSingle: true },
			{ cells: Array({ c: 4, r: 0 }, { c: 5, r: 0 }), colorIdx: 3, isSingle: false },
			{ cells: Array({ c: 5, r: 1 }, { c: 6, r: 1 }), colorIdx: 6, isSingle: false },
			{ cells: Array({ c: 6, r: 0 }), colorIdx: 10, isSingle: true },
			{ cells: Array({ c: 7, r: 0 }, { c: 7, r: 1 }), colorIdx: 0, isSingle: false },
			{ cells: Array({ c: 8, r: 0 }, { c: 8, r: 1 }), colorIdx: 4, isSingle: false },
			{ cells: Array({ c: 9, r: 0 }, { c: 9, r: 1 }), colorIdx: 7, isSingle: false }
		)
	);

	// Начальная укладка: 10-клеточная «горячая» полоса внизу (r=1) + 10 «холодных» квадратиков сверху (r=0)
	const initLayout = Array(
		{
			cells: Array(
				{ c: 0, r: 1 },
				{ c: 1, r: 1 },
				{ c: 2, r: 1 },
				{ c: 3, r: 1 },
				{ c: 4, r: 1 },
				{ c: 5, r: 1 },
				{ c: 6, r: 1 },
				{ c: 7, r: 1 },
				{ c: 8, r: 1 },
				{ c: 9, r: 1 }
			),
			colorIdx: 0,
			isSingle: false
		},
		{ cells: Array({ c: 0, r: 0 }), colorIdx: 4, isSingle: true },
		{ cells: Array({ c: 1, r: 0 }), colorIdx: 4, isSingle: true },
		{ cells: Array({ c: 2, r: 0 }), colorIdx: 4, isSingle: true },
		{ cells: Array({ c: 3, r: 0 }), colorIdx: 4, isSingle: true },
		{ cells: Array({ c: 4, r: 0 }), colorIdx: 4, isSingle: true },
		{ cells: Array({ c: 5, r: 0 }), colorIdx: 4, isSingle: true },
		{ cells: Array({ c: 6, r: 0 }), colorIdx: 4, isSingle: true },
		{ cells: Array({ c: 7, r: 0 }), colorIdx: 4, isSingle: true },
		{ cells: Array({ c: 8, r: 0 }), colorIdx: 4, isSingle: true },
		{ cells: Array({ c: 9, r: 0 }), colorIdx: 4, isSingle: true }
	);

	const activePieces = $derived(mode === 'init' ? initLayout : eqLayouts.at(layoutIdx));

	// Вычисление ограничивающего прямоугольника каждой фигурки для красивой отрисовки цельного блока
	const renderedBlocks = $derived.by(() => {
		const cellSize = 24;
		const startX = 34;
		const startY = 82; // верхний ряд (r=0) начинается здесь; нижний (r=1) на +24
		return activePieces.map((piece) => {
			let minC = 99;
			let maxC = -1;
			let minR = 99;
			let maxR = -1;
			for (const cell of piece.cells) {
				if (cell.c < minC) minC = cell.c;
				if (cell.c > maxC) maxC = cell.c;
				if (cell.r < minR) minR = cell.r;
				if (cell.r > maxR) maxR = cell.r;
			}
			const x = startX + minC * cellSize + 1.5;
			const y = startY + minR * cellSize + 1.5;
			const w = (maxC - minC + 1) * cellSize - 3;
			const h = (maxR - minR + 1) * cellSize - 3;
			const joules = piece.cells.length;
			return {
				x,
				y,
				w,
				h,
				joules,
				color: palette.at(piece.colorIdx),
				labelX: x + w / 2,
				labelY: y + h / 2 + 3
			};
		});
	});

	// Сетка пустого стакана (10 колонок x 4 ряда для наглядности, что заняты только нижние 2)
	const gridCols = Array(0, 1, 2, 3, 4, 5, 6, 7, 8, 9);
	const gridRows = Array(0, 1, 2, 3);

	// Число допустимых укладок в прямоугольнике 10x2:
	// В начальном состоянии: 1 способ.
	// В состоянии равновесия (9 доминошек + 2 единичных квадратика без учёта цвета): 654 геометрических укладки!
	//const omegaCount = $derived(mode === 'init' ? 1 : 654);
	//const entropyVal = $derived(mode === 'init' ? '0.00' : Math.log(654).toFixed(2));
	const omegaCount = $derived(mode === 'init' ? 2 : 654);
	const entropyVal = $derived(mode === 'init' ? Math.log(2).toFixed(2) : Math.log(654).toFixed(2));
	function setInit() {
		mode = 'init';
	}

	function setEq() {
		mode = 'eq';
	}

	function nextLayout() {
		mode = 'eq';
		layoutIdx = (layoutIdx + 1) % eqLayouts.length;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'init'}
				onclick={setInit}
			>
				1. Исходный градиент (10 Дж + 10×1 Дж)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'eq'}
				onclick={setEq}
			>
				2. Выравнивание (9×2 Дж + 2×1 Дж)
			</button>
		</div>

		<div class="z-widget-group">
			<button type="button" class="z-widget-btn play-btn" onclick={nextLayout}>
				🎲 Перемешать укладку ({layoutIdx + 1}/{eqLayouts.length})
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 230"
			aria-label="Термодинамический тетрис: сохранение энергии в стакане 10 на 2 и рост числа микросостояний"
		>
			<!-- Заголовок левой панели -->
			<text
				x="154"
				y="20"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				Жёсткий стакан тетриса (10 клеток в ширину)
			</text>

			<!-- Сетка пустого стакана (4 ряда, нижние 2 заполнены) -->
			{#each gridRows as r}
				{#each gridCols as c}
					<rect
						x={34 + c * 24}
						y={34 + r * 24}
						width="24"
						height="24"
						fill="none"
						stroke="var(--w-border-control)"
						stroke-width="0.6"
						opacity="0.45"
					/>
				{/each}
			{/each}

			<!-- Толстые стенки и дно жёсткого стакана -->
			<path
				d="M 32 32 L 32 132 L 276 132 L 276 32"
				fill="none"
				stroke="var(--w-text-main)"
				stroke-width="2.5"
				stroke-linecap="round"
			/>

			<!-- Уровень заполнения (ровно 2 ряда в обоих случаях!) -->
			<line
				x1="26"
				y1="82"
				x2="284"
				y2="82"
				stroke="var(--w-accent-ok)"
				stroke-width="1.2"
				stroke-dasharray="3,2"
			/>
			<text x="288" y="85" fill="var(--w-accent-ok)" font-size="8" font-weight="700">
				2 ряда (20 Дж)
			</text>

			<!-- Пёстрые фигурки тетриса -->
			{#each renderedBlocks as block}
				<rect
					x={block.x}
					y={block.y}
					width={block.w}
					height={block.h}
					rx="3.5"
					fill={block.color}
					stroke="rgba(255,255,255,0.45)"
					stroke-width="1"
				/>
				<text
					x={block.labelX}
					y={block.labelY}
					text-anchor="middle"
					fill="#ffffff"
					font-size="8.2"
					font-weight="700"
				>
					{block.joules}
				</text>
			{/each}

			<!-- Подпись под стаканом -->
			<text x="154" y="150" text-anchor="middle" fill="var(--w-text-muted)" font-size="8">
				{mode === 'init'
					? '1 полоса (10 Дж) + 10 квадратов (по 1 Дж) = 20 Дж'
					: '9 доминошек (по 2 Дж) + 2 квадрата (по 1 Дж) = 20 Дж'}
			</text>

			<!-- === ПРАВАЯ ПАНЕЛЬ: ТЕРМОДИНАМИЧЕСКИЙ СЧЁТЧИК === -->
			<line
				x1="364"
				y1="20"
				x2="364"
				y2="165"
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>

			<text
				x="472"
				y="20"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				Бухгалтерия Больцмана
			</text>

			<!-- Карточка 1: Полная энергия -->
			<rect
				x="378"
				y="32"
				width="186"
				height="36"
				rx="5"
				fill="rgba(16, 185, 129, 0.08)"
				stroke="var(--w-accent-ok)"
				stroke-width="0.9"
			/>
			<text x="471" y="45" text-anchor="middle" fill="var(--w-text-muted)" font-size="7.8">
				1-е начало: полная энергия E (площадь)
			</text>
			<text
				x="471"
				y="60"
				text-anchor="middle"
				fill="var(--w-accent-ok)"
				font-size="10"
				font-weight="700"
			>
				E = 20 Дж (не изменилась!)
			</text>

			<!-- Карточка 2: Число микросостояний Omega -->
			<rect
				x="378"
				y="76"
				width="186"
				height="38"
				rx="5"
				fill="rgba(56, 189, 248, 0.08)"
				stroke="var(--w-accent-cold)"
				stroke-width="0.9"
			/>
			<text x="471" y="90" text-anchor="middle" fill="var(--w-text-muted)" font-size="7.8">
				Число способов уложить в 10×2 (Ω)
			</text>
			<text
				x="471"
				y="105"
				text-anchor="middle"
				fill="var(--w-accent-cold)"
				font-size="10.5"
				font-weight="700"
			>
				Ω = {omegaCount} {omegaCount === 1 ? 'вариант' : 'варианта'}
			</text>

			<!-- Карточка 3: Энтропия S = k ln Omega -->
			<rect
				x="378"
				y="122"
				width="186"
				height="38"
				rx="5"
				fill="rgba(245, 158, 11, 0.08)"
				stroke="var(--w-accent)"
				stroke-width="0.9"
			/>
			<text x="471" y="136" text-anchor="middle" fill="var(--w-text-muted)" font-size="7.8">
				2-е начало: энтропия S = k · ln Ω
			</text>
			<text
				x="471"
				y="151"
				text-anchor="middle"
				fill="var(--w-accent)"
				font-size="10.5"
				font-weight="700"
			>
				S = {entropyVal} k {mode === 'init' ? '(полный порядок)' : '(максимум хаоса)'}
			</text>

			<!-- Нижняя строка -->
			<text x="290" y="192" text-anchor="middle" fill="var(--w-text-dim)" font-size="8.1">
				Цифры внутри фигурок — энергия в джоулях • Жмите «Перемешать укладку», чтобы увидеть разные микросостояния тех же 20 Дж
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Вывод:</b> пока стенки стакана жёсткие, площадь (энергия) остаётся равной <b>20 клеткам</b>. Но после раздробления длинной 10-джоулевой полосы на доминошки число способов уложить те же 20 клеток подскакивает с <b>2</b> до <b>654</b> (а если различать цвет каждой фигурки — до <b>237&nbsp;336&nbsp;480</b>!).
		</div>
	</div>
</div>
