<script>
	import '#lib/styles/widget.scss';

	let step = $state(0); // 0..8 шагов перемешивания
	let gridDivs = $state(10); // 5 (грубая сетка), 10 (средняя), 20 (мелкая)
	let showGrid = $state(true);
	let playing = $state(false);

	const maxSteps = 8;
	const boxSize = 216; // размер квадрата в SVG (делится на 5, 10, 20 с минимальной погрешностью)
	const leftX = 36;
	const rightX = 328;
	const topY = 38;

	// Генерируем 900 точек начальной капли в левом верхнем углу: x ∈ [0.05, 0.25], y ∈ [0.05, 0.25]
	// Площадь капли строго 0.2 * 0.2 = 0.04 (4.0% от всего фазового пространства)
	const initialPoints = Array.from({ length: 900 }, (_, i) => {
		const col = i % 30;
		const row = Math.floor(i / 30);
		return {
			x: 0.05 + ((col + 0.5) / 30) * 0.2,
			y: 0.05 + ((row + 0.5) / 30) * 0.2
		};
	});

	// Отображение пекаря (строго сохраняет фазовый объём/площадь!)
	function applyBakersStep(pt) {
		if (pt.x < 0.5) {
			return {
				x: 2 * pt.x,
				y: 0.5 * pt.y
			};
		}
		return {
			x: 2 * pt.x - 1,
			y: 0.5 * pt.y + 0.5
		};
	}

	// Вычисляем координаты всех точек на текущем шаге
	const currentPoints = $derived.by(() => {
		let pts = initialPoints;
		for (let s = 0; s < step; s++) {
			pts = pts.map(applyBakersStep);
		}
		return pts;
	});

	// Подсчёт ячеек Больцмана, в которые попала хотя бы одна чернильная точка
	const coarseCells = $derived.by(() => {
		const total = gridDivs * gridDivs;
		const occupied = new Set();

		for (const pt of currentPoints) {
			const gx = Math.min(gridDivs - 1, Math.floor(pt.x * gridDivs));
			const gy = Math.min(gridDivs - 1, Math.floor(pt.y * gridDivs));
			occupied.add(gy * gridDivs + gx);
		}

		const list = [];
		const cellSize = boxSize / gridDivs;
		for (let r = 0; r < gridDivs; r++) {
			for (let c = 0; c < gridDivs; c++) {
				const idx = r * gridDivs + c;
				list.push({
					key: idx,
					x: rightX + c * cellSize,
					y: topY + r * cellSize,
					size: cellSize,
					active: occupied.has(idx)
				});
			}
		}

		return {
			list,
			occupiedCount: occupied.size,
			totalCount: total,
			percent: ((occupied.size / total) * 100).toFixed(1)
		};
	});

	// Линии координатной сетки для левого и правого квадратов
	const gridLines = $derived.by(() => {
		const lines = [];
		for (let i = 1; i < gridDivs; i++) {
			lines.push((i / gridDivs) * boxSize);
		}
		return lines;
	});

	// Сводка в подвал виджета
	const footerSummary = $derived.by(() => {
		if (step === 0) {
			return {
				title: 'Исходное состояние (t = 0)',
				text: 'Капля чернил занимает ровно 4.0% фазового квадрата. Нажмите «Следующий такт» или «Пуск», чтобы проследить, как эволюция по законам механики вытягивает её в тончайшие нити.'
			};
		}
		if (step < 4) {
			return {
				title: `Такт ${step}: растяжение и складывание`,
				text: `Капля вытянулась в ${Math.pow(2, step)} раз и стала во столько же раз тоньше. Истинная площадь чернил по Лиувиллю по-прежнему 4.0%, но огрублённый объём Больцмана уже вырос до ${coarseCells.percent}%.`
			};
		}
		return {
			title: `Такт ${step}: иллюзия равновесия`,
			text: `Тончайшая паутина Лиувилля пронизала почти весь сосуд (${coarseCells.occupiedCount} из ${coarseCells.totalCount} ячеек заняты). Для наблюдателя с конечной «лупой» чернила равномерно заполнили ${coarseCells.percent}% пространства, хотя реальная площадь не изменилась ни на йоту.`
		};
	});

	$effect(() => {
		if (!playing) return;
		const timer = setInterval(() => {
			if (step >= maxSteps) {
				playing = false;
			} else {
				step += 1;
			}
		}, 650);
		return () => clearInterval(timer);
	});

	function togglePlay() {
		if (playing) {
			playing = false;
			return;
		}
		if (step >= maxSteps) {
			step = 0;
		}
		playing = true;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button type="button" class="z-widget-btn play-btn" onclick={togglePlay}>
				{playing ? '⏸ Пауза' : step >= maxSteps ? '↻ Сначала' : '▶ Пуск'}
			</button>
			<button
				type="button"
				class="z-widget-btn"
				disabled={step === 0}
				onclick={() => {
					playing = false;
					step = Math.max(0, step - 1);
				}}
			>
				← Назад
			</button>
			<button
				type="button"
				class="z-widget-btn"
				disabled={step >= maxSteps}
				onclick={() => {
					playing = false;
					step = Math.min(maxSteps, step + 1);
				}}
			>
				Такт +1 →
			</button>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Ячейки Больцмана:</span>
			<button
				type="button"
				class="z-widget-btn"
				class:active={gridDivs === 5}
				onclick={() => (gridDivs = 5)}
			>
				5×5
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={gridDivs === 10}
				onclick={() => (gridDivs = 10)}
			>
				10×10
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={gridDivs === 20}
				onclick={() => (gridDivs = 20)}
			>
				20×20
			</button>
		</div>

		<div class="z-widget-group">
			<label class="z-widget-check">
				<input type="checkbox" bind:checked={showGrid} />
				<span>Сетка огрубления</span>
			</label>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 282"
			aria-label="Сравнение точного фазового объёма Лиувилля и огрублённых ячеек Больцмана"
		>
			<!-- Заголовок и счётчик левого квадрата (Лиувилль) -->
			<text
				x={leftX + boxSize / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Взгляд архивариуса (Лиувилль)
			</text>
			<text
				x={leftX + boxSize / 2}
				y="31"
				text-anchor="middle"
				fill="var(--w-accent-cold)"
				font-size="8.4"
				font-weight="700"
			>
				Точная площадь капли: 4.0% (const)
			</text>

			<!-- Фон левого фазового пространства -->
			<rect
				x={leftX}
				y={topY}
				width={boxSize}
				height={boxSize}
				fill="rgba(56, 189, 248, 0.04)"
				stroke="var(--w-text-muted)"
				stroke-width="1.4"
			/>

			<!-- Тонкая сетка на левом квадрате (для ориентира) -->
			{#if showGrid}
				{#each gridLines as pos}
					<line
						x1={leftX + pos}
						y1={topY}
						x2={leftX + pos}
						y2={topY + boxSize}
						stroke="var(--w-border-subtle)"
						stroke-width="0.7"
					/>
					<line
						x1={leftX}
						y1={topY + pos}
						x2={leftX + boxSize}
						y2={topY + pos}
						stroke="var(--w-border-subtle)"
						stroke-width="0.7"
					/>
				{/each}
			{/if}

			<!-- Микроточки чернил (сохраняют истинную площадь) -->
			{#each currentPoints as pt}
				<circle
					cx={leftX + pt.x * boxSize}
					cy={topY + pt.y * boxSize}
					r="1.35"
					fill="var(--w-accent-cold)"
				/>
			{/each}

			<!-- Подписи осей фазового пространства (q и p) -->
			<text
				x={leftX + boxSize / 2}
				y={topY + boxSize + 14}
				text-anchor="middle"
				fill="var(--w-text-dim)"
				font-size="8.2"
			>
				Координата q →
			</text>
			<text
				x={leftX - 10}
				y={topY + boxSize / 2}
				text-anchor="middle"
				fill="var(--w-text-dim)"
				font-size="8.2"
				transform="rotate(-90, {leftX - 10}, {topY + boxSize / 2})"
			>
				Импульс p →
			</text>

			<!-- Стрелка перехода между мирами в центре -->
			<g transform="translate(290, 146)">
				<text x="0" y="-16" text-anchor="middle" fill="var(--w-text-dim)" font-size="7.8">
					Огрубление
				</text>
				<text x="0" y="-6" text-anchor="middle" fill="var(--w-text-dim)" font-size="7.8">
					(лупа)
				</text>
				<line
					x1="-18"
					y1="4"
					x2="14"
					y2="4"
					stroke="var(--w-accent)"
					stroke-width="2"
				/>
				<polygon points="20,4 11,0 11,8" fill="var(--w-accent)" />
				<text x="0" y="22" text-anchor="middle" fill="var(--w-text-muted)" font-size="8.2" font-weight="700">
					Такт {step}/{maxSteps}
				</text>
			</g>

			<!-- Заголовок и счётчик правого квадрата (Больцман) -->
			<text
				x={rightX + boxSize / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Взгляд наблюдателя (Больцман)
			</text>
			<text
				x={rightX + boxSize / 2}
				y="31"
				text-anchor="middle"
				fill="var(--w-accent)"
				font-size="8.4"
				font-weight="700"
			>
				Занято ячеек W: {coarseCells.percent}% ({coarseCells.occupiedCount}/{coarseCells.totalCount})
			</text>

			<!-- Фон правого квадрата -->
			<rect
				x={rightX}
				y={topY}
				width={boxSize}
				height={boxSize}
				fill="rgba(245, 158, 11, 0.03)"
				stroke="var(--w-text-muted)"
				stroke-width="1.4"
			/>

			<!-- Огрублённые ячейки Больцмана -->
			{#each coarseCells.list as cell}
				<rect
					x={cell.x}
					y={cell.y}
					width={cell.size}
					height={cell.size}
					fill={cell.active ? 'rgba(245, 158, 11, 0.42)' : 'transparent'}
					stroke={showGrid ? 'var(--w-border-control)' : 'none'}
					stroke-width="0.6"
				/>
			{/each}

			<!-- Поверх ячеек показываем сами нити чернил, чтобы видеть, что внутри -->
			{#each currentPoints as pt}
				<circle
					cx={rightX + pt.x * boxSize}
					cy={topY + pt.y * boxSize}
					r="1.15"
					fill="var(--w-accent-cold)"
					opacity="0.85"
				/>
			{/each}

			<text
				x={rightX + boxSize / 2}
				y={topY + boxSize + 14}
				text-anchor="middle"
				fill="var(--w-text-dim)"
				font-size="8.2"
			>
				Макросостояние (энтропия S = k ln W)
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{footerSummary.title}.</b> {footerSummary.text}
		</div>
	</div>
</div>
