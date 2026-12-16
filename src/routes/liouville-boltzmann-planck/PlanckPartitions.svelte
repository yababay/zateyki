<script>
	import '#lib/styles/widget.scss';

	let pCount = $state(5); // число монеток-квантов P
	let nCount = $state(4); // число осцилляторов N (перегородок будет N - 1)
	let barPositions = $state([2, 5, 7]); // индексы перегородок в общем ряду из P + N - 1 мест

	const fact =[1, 1, 2, 6, 24, 120, 720, 5040, 40320, 362880, 3628800]; // факториалы от 0 до 10

	function resetBars(p, n) {
		const total = p + n - 1;
		const barsNeeded = n - 1;
		const next = [];
		for (let i = 1; i <= barsNeeded; i++) {
			next.push(Math.floor((i * total) / n));
		}
		barPositions = next;
	}

	function setCoins(p) {
		pCount = p;
		resetBars(pCount, nCount);
	}

	function setOscillators(n) {
		nCount = n;
		resetBars(pCount, nCount);
	}

	function shuffleBars() {
		const total = pCount + nCount - 1;
		const pool = Array.from({ length: total }, (_, i) => i);
		for (let i = pool.length - 1; i > 0; i--) {
			const j = Math.floor(Math.random() * (i + 1));
			const tmp = pool[i];
			pool[i] = pool[j];
			pool[j] = tmp;
		}
		barPositions = pool.slice(0, nCount - 1).sort((a, b) => a - b);
	}

	// Клик по монетке переносит на её место ближайшую перегородку
	function moveNearestBarTo(slotIdx) {
		if (barPositions.includes(slotIdx)) return;
		let nearestIdx = 0;
		let minDist = Infinity;
		for (let i = 0; i < barPositions.length; i++) {
			const dist = Math.abs(barPositions[i] - slotIdx);
			if (dist < minDist) {
				minDist = dist;
				nearestIdx = i;
			}
		}
		const updated = [...barPositions];
		updated[nearestIdx] = slotIdx;
		barPositions = updated.sort((a, b) => a - b);
	}

	// Формируем геометрию верхнего ряда (монетки + перегородки) и нижних «касс»-осцилляторов
	const layout = $derived.by(() => {
		const totalSlots = pCount + nCount - 1;
		const barSet = new Set(barPositions);
		const stageWidth = 532;
		const startX = 24;
		const stepX = stageWidth / totalSlots;

		const slots = [];
		const bins = [];
		let currentCoins = 0;

		for (let i = 0; i < totalSlots; i++) {
			const isBar = barSet.has(i);
			slots.push({
				index: i,
				isBar,
				cx: startX + (i + 0.5) * stepX,
				slotWidth: stepX
			});

			if (isBar) {
				bins.push(currentCoins);
				currentCoins = 0;
			} else {
				currentCoins += 1;
			}
		}
		bins.push(currentCoins);

		const binGap = 10;
		const binWidth = (stageWidth - binGap * (nCount - 1)) / nCount;
		const oscillators = bins.map((coins, idx) => ({
			index: idx,
			coins,
			x: startX + idx * (binWidth + binGap),
			width: binWidth,
			cx: startX + idx * (binWidth + binGap) + binWidth / 2,
			coinDots: Array.from({ length: coins }, (_, cIdx) => cIdx)
		}));

		const barsCount = nCount - 1;
		const w = fact[totalSlots] / (fact[pCount] * fact[barsCount]);
		const sOverK = Math.log(w).toFixed(2);

		return {
			totalSlots,
			barsCount,
			slots,
			oscillators,
			w,
			sOverK
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Монетки P:</span>
			{#each [3, 5, 7] as p}
				<button
					type="button"
					class="z-widget-btn"
					class:active={pCount === p}
					onclick={() => setCoins(p)}
				>
					{p}ε
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Осцилляторы N:</span>
			{#each [3, 4, 5] as n}
				<button
					type="button"
					class="z-widget-btn"
					class:active={nCount === n}
					onclick={() => setOscillators(n)}
				>
					{n} шт.
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<button type="button" class="z-widget-btn" onclick={shuffleBars}>
				↻ Перемешать перегородки
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 264"
			aria-label="Комбинаторная схема шаров и перегородок Макса Планка"
		>
			<!-- Заголовок верхнего ряда -->
			<text
				x="290"
				y="20"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Общий ряд: {pCount} монеток + {layout.barsCount} перегородки = {layout.totalSlots} мест (кликните по монетке)
			</text>

			<!-- Подложка общего ряда -->
			<rect
				x="20"
				y="30"
				width="540"
				height="54"
				rx="7"
				fill="rgba(255, 255, 255, 0.02)"
				stroke="var(--w-border-subtle)"
				stroke-width="1"
			/>

			<!-- Элементы ряда: монетки ε и перегородки -->
			{#each layout.slots as slot}
				<g
					style={slot.isBar ? 'cursor: default' : 'cursor: pointer'}
					onclick={() => moveNearestBarTo(slot.index)}
					role="button"
					tabindex="0"
					onkeydown={(ev) => {
						if (ev.key === 'Enter' || ev.key === ' ') moveNearestBarTo(slot.index);
					}}
				>
					<rect
						x={slot.cx - slot.slotWidth / 2}
						y="31"
						width={slot.slotWidth}
						height="52"
						fill="transparent"
					/>

					{#if slot.isBar}
						<!-- Перегородка -->
						<rect
							x={slot.cx - 3}
							y="35"
							width="6"
							height="44"
							rx="3"
							fill="var(--w-accent-cold)"
						/>
					{:else}
						<!-- Монетка-квант ε -->
						<circle
							cx={slot.cx}
							cy="57"
							r="13"
							fill="rgba(245, 158, 11, 0.2)"
							stroke="var(--w-accent)"
							stroke-width="1.5"
						/>
						<text
							x={slot.cx}
							y="60.5"
							text-anchor="middle"
							fill="var(--w-accent)"
							font-size="10.5"
							font-weight="700"
						>
							ε
						</text>
					{/if}
				</g>
			{/each}

			<!-- Заголовок нижнего ряда (осцилляторы-кассы) -->
			<text
				x="290"
				y="104"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.8"
				font-weight="700"
			>
				2. Как монетки распределились по {nCount} осцилляторам-кассам:
			</text>

			<!-- Ячейки осцилляторов -->
			{#each layout.oscillators as osc}
				<rect
					x={osc.x}
					y="112"
					width={osc.width}
					height="62"
					rx="6"
					fill={osc.coins > 0 ? 'rgba(245, 158, 11, 0.08)' : 'rgba(148, 163, 184, 0.04)'}
					stroke={osc.coins > 0 ? 'var(--w-accent)' : 'var(--w-border-control)'}
					stroke-width="1"
				/>

				<text
					x={osc.cx}
					y="126"
					text-anchor="middle"
					fill="var(--w-text-dim)"
					font-size="8"
				>
					Осциллятор №{osc.index + 1}
				</text>

				{#if osc.coins === 0}
					<text
						x={osc.cx}
						y="148"
						text-anchor="middle"
						fill="var(--w-text-dim)"
						font-size="8.5"
						font-style="italic"
					>
						пусто (0)
					</text>
				{:else}
					{#each osc.coinDots as cIdx}
						<circle
							cx={osc.cx - ((osc.coins - 1) * 13) / 2 + cIdx * 13}
							cy="145"
							r="5.2"
							fill="var(--w-accent)"
						/>
					{/each}
				{/if}

				<text
					x={osc.cx}
					y="167"
					text-anchor="middle"
					fill={osc.coins > 0 ? 'var(--w-text-main)' : 'var(--w-text-dim)'}
					font-size="8.8"
					font-weight="700"
				>
					{osc.coins}ε
				</text>
			{/each}

			<!-- Итоговая карточка расчёта Планка-Больцмана -->
			<rect
				x="20"
				y="188"
				width="540"
				height="62"
				rx="7"
				fill="rgba(56, 189, 248, 0.07)"
				stroke="var(--w-accent-cold)"
				stroke-width="0.9"
			/>

			<text x="34" y="207" fill="var(--w-text-muted)" font-size="8.4">
				Число способов расставить {layout.barsCount} перегородки среди {layout.totalSlots} мест:
			</text>
			<text x="34" y="229" fill="var(--w-text-main)" font-size="11.5" font-weight="700">
				W = ({pCount} + {nCount} − 1)! / ({pCount}! · {layout.barsCount}!) = {layout.totalSlots}! / ({pCount}! · {layout.barsCount}!) ={' '}
				<tspan fill="var(--w-accent)" font-size="13.5">{layout.w}</tspan>
			</text>
			<text x="34" y="243" fill="var(--w-accent-cold)" font-size="8.5" font-weight="700">
				Энтропия ансамбля: S / k = ln({layout.w}) ≈ {layout.sOverK}   •   Текущий расклад — 1 из {layout.w} вариантов
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Зачем нужны перегородки?</b> Чтобы разделить {nCount} осцилляторов, хватает {layout.barsCount} перегородок. Если две перегородки встают рядом — осциллятору достаётся 0 монеток; если на краю — пустует крайний.
		</div>
	</div>
</div>
