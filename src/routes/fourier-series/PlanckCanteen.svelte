<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 286;

	// Зона 1: Очередь групп (слева)
	const QUEUE_X = 16;
	const QUEUE_Y = 34;
	const QUEUE_W = 248;
	const QUEUE_H = 204;

	// Зона 2: График распределения "горки еды" — Шляпа Планка (справа)
	const PLOT_X = 306;
	const PLOT_Y = 34;
	const PLOT_W = 256;
	const PLOT_H = 186;
	const BASE_Y = PLOT_Y + PLOT_H;

	const PRESETS = Array(
		{ temp: 2500, hScale: 1.0, label: 'Тёплая печь' },
		{ temp: 5500, hScale: 1.0, label: 'Солнце (5500 К)' },
		{ temp: 11000, hScale: 1.0, label: 'Синяя звезда' },
		{ temp: 5500, hScale: 0.08, label: 'Без талонов (h→0)' }
	);

	// Показательные группы посетителей для наглядной очереди
	const SAMPLE_GROUPS = Array(
		{ k: 1, name: 'Одиночка (радио)', dots: 1 },
		{ k: 3, name: 'Семья (ИК)', dots: 3 },
		{ k: 6, name: 'Бригада (красный)', dots: 6 },
		{ k: 10, name: 'Отряд (синий)', dots: 10 },
		{ k: 15, name: 'Банда (УФ)', dots: 15 },
		{ k: 22, name: 'Орда (рентген)', dots: 22 }
	);

	let temp = $state(5500);
	let hScale = $state(1.0);

	const canteenData = $derived.by(() => {
		const maxK = 36;
		const items = Array();

		// Нормировочный масштаб: при T=5500 и hScale=1 пик шляпы приходится примерно на k=8..9
		const kT_ref = 3.1;
		const thermalBudget = (temp / 5500) * kT_ref;
		const ticketCost = Math.max(0.05, hScale);

		let maxShare = 0;

		for (let k = 1; k <= maxK; k += 1) {
			const groupDemand = k * ticketCost; // сколько еды требует вся группа разом
			const ratio = groupDemand / thermalBudget;

			// Среднее число обслуженных групп (формула Планка / Бозе-Эйнштейна)
			const occ = ratio > 40 ? 0 : 1 / (Math.exp(ratio) - 1);

			// Плотность гармоник пропорциональна k^2, энергия группы = k * ticketCost
			// В единицах kT нормируем для наглядности шляпы
			const energyShare = k * k * groupDemand * occ;
			const passProb = Math.min(1, occ / (thermalBudget / groupDemand));

			if (energyShare > maxShare) {
				maxShare = energyShare;
			}

			items.push({
				k,
				groupDemand,
				occ,
				energyShare,
				passProb
			});
		}

		// Фиксированная шкала по Y для стандартных режимов, чтобы при росте T горка росла вверх
		const yScaleMax = hScale < 0.25 ? maxShare * 1.05 : 95;

		let curvePts = '';
		let areaPts = `${PLOT_X},${BASE_Y} `;
		let classicalPts = '';

		const bars = Array();
		const slotW = PLOT_W / maxK;

		for (let i = 0; i < items.length; i += 1) {
			const it = items[i];
			const cx = PLOT_X + (i + 0.5) * slotW;
			const normH = Math.min(1.08, it.energyShare / yScaleMax);
			const cy = BASE_Y - normH * (PLOT_H - 12);

			curvePts += `${cx.toFixed(1)},${cy.toFixed(1)} `;
			areaPts += `${cx.toFixed(1)},${cy.toFixed(1)} `;

			// Классическая кривая Рэлея-Джинса (без талонов, h -> 0): k^2 * kT
			const classEnergy = it.k * it.k * thermalBudget;
			const classNorm = classEnergy / yScaleMax;
			if (classNorm <= 1.15) {
				const cly = BASE_Y - classNorm * (PLOT_H - 12);
				classicalPts += `${cx.toFixed(1)},${cly.toFixed(1)} `;
			}

			bars.push({
				k: it.k,
				bx: PLOT_X + i * slotW + 0.8,
				by: cy,
				bw: Math.max(1.5, slotW - 1.6),
				bh: Math.max(0, BASE_Y - cy),
				passProb: it.passProb
			});
		}

		areaPts += `${PLOT_X + PLOT_W},${BASE_Y}`;

		// Состояние 6 показательных групп в очереди слева
		const queueRows = Array();
		for (let g = 0; g < SAMPLE_GROUPS.length; g += 1) {
			const sg = SAMPLE_GROUPS[g];
			const demand = sg.k * ticketCost;
			const ratio = demand / thermalBudget;
			const admitted = ratio <= 1.35;
			const tight = ratio > 1.35 && ratio <= 2.6;

			let statusText = 'Пускают';
			let statusColor = '#22c55e';
			if (tight) {
				statusText = 'Редко (очередь)';
				statusColor = '#eab308';
			} else if (!admitted) {
				statusText = 'Гонят прочь!';
				statusColor = '#ef4444';
			}

			const dotList = Array();
			const maxDrawDots = Math.min(sg.dots, 14);
			for (let d = 0; d < maxDrawDots; d += 1) {
				dotList.push(d);
			}

			queueRows.push({
				k: sg.k,
				name: sg.name,
				y: QUEUE_Y + 26 + g * 30,
				admitted,
				tight,
				statusText,
				statusColor,
				dotList,
				extraDots: sg.dots > maxDrawDots ? sg.dots - maxDrawDots : 0
			});
		}

		return {
			curvePts: curvePts.trim(),
			areaPts: areaPts.trim(),
			classicalPts: classicalPts.trim(),
			bars,
			queueRows,
			isCatastrophe: hScale < 0.25
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Котёл (температура): <b>{temp} К</b></span>
			<input type="range" min="2000" max="12000" step="250" bind:value={temp} />
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Норма талона (h): <b>{Math.round(hScale * 100)}%</b></span>
			<input type="range" min="0.08" max="1.6" step="0.04" bind:value={hScale} />
		</div>

		<div class="z-widget-group">
			{#each PRESETS as p}
				<button
					type="button"
					class="z-widget-btn"
					class:active={temp === p.temp && Math.abs(hScale - p.hScale) < 0.03}
					onclick={() => {
						temp = p.temp;
						hScale = p.hScale;
					}}
				>
					{p.label}
				</button>
			{/each}
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Столовая Планка: распределение горки энергии между группами разной численности"
		>
			<!-- ЛЕВАЯ ЧАСТЬ: ВХОД В СТОЛОВУЮ И ОЧЕРЕДЬ ГРУПП -->
			<text
				x={QUEUE_X + QUEUE_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Очередь у входа (группы по k едоков)
			</text>

			<rect
				x={QUEUE_X}
				y={QUEUE_Y}
				width={QUEUE_W}
				height={QUEUE_H}
				rx="4"
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Линия фейс-контроля (порог котла) -->
			<line
				x1={QUEUE_X + 158}
				y1={QUEUE_Y + 6}
				x2={QUEUE_X + 158}
				y2={QUEUE_Y + QUEUE_H - 6}
				stroke="var(--w-accent)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>
			<text
				x={QUEUE_X + 158}
				y={QUEUE_Y + 13}
				text-anchor="middle"
				fill="var(--w-accent)"
				font-size="7.5"
				font-weight="700"
			>
				Порог раздачи
			</text>

			{#each canteenData.queueRows as row}
				<line
					x1={QUEUE_X + 6}
					y1={row.y + 11}
					x2={QUEUE_X + QUEUE_W - 6}
					y2={row.y + 11}
					stroke="var(--w-border-subtle)"
					stroke-width="0.7"
				/>

				<!-- Название группы -->
				<text x={QUEUE_X + 8} y={row.y - 3} fill="var(--w-text-main)" font-size="8.2" font-weight="600">
					{row.name}
				</text>

				<!-- Человечки / талоны в группе -->
				{#each row.dotList as d}
					<circle
						cx={QUEUE_X + 11 + d * 8.5}
						cy={row.y + 5}
						r="3"
						fill={row.statusColor}
						fill-opacity={row.admitted ? '0.95' : row.tight ? '0.7' : '0.35'}
					/>
				{/each}
				{#if row.extraDots > 0}
					<text
						x={QUEUE_X + 132}
						y={row.y + 7.5}
						fill={row.statusColor}
						font-size="7.5"
						font-weight="700"
					>
						+{row.extraDots}
					</text>
				{/if}

				<!-- Вердикт директора столовой -->
				<text
					x={QUEUE_X + QUEUE_W - 8}
					y={row.y + 3}
					text-anchor="end"
					fill={row.statusColor}
					font-size="8"
					font-weight="700"
				>
					{row.statusText}
				</text>
			{/each}

			<text
				x={QUEUE_X + QUEUE_W / 2}
				y="254"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8"
			>
				Каждый кружок — 1 талон (h). Группа проходит только целиком!
			</text>

			<!-- ПРАВАЯ ЧАСТЬ: ГОРКА ЕДЫ (ПЛАНКОВСКАЯ ШЛЯПА) -->
			<text
				x={PLOT_X + PLOT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Делёж «горки еды» — Шляпа Планка
			</text>

			<rect
				x={PLOT_X}
				y={PLOT_Y}
				width={PLOT_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Столбцы энергии по гармоникам -->
			{#each canteenData.bars as bar}
				<rect
					x={bar.bx}
					y={bar.by}
					width={bar.bw}
					height={bar.bh}
					fill={canteenData.isCatastrophe ? '#ef4444' : 'var(--w-accent)'}
					fill-opacity="0.28"
				/>
			{/each}

			<!-- Заливка под кривой Планка -->
			<polygon
				points={canteenData.areaPts}
				fill={canteenData.isCatastrophe ? '#ef4444' : 'var(--w-accent)'}
				fill-opacity="0.16"
			/>

			<!-- Классическая катастрофа Рэлея-Джинса (пунктир) -->
			<polyline
				points={canteenData.classicalPts}
				fill="none"
				stroke="#ef4444"
				stroke-width="1.3"
				stroke-dasharray="4,3"
			/>

			<!-- Итоговая огибающая "Шляпа Планка" -->
			<polyline
				points={canteenData.curvePts}
				fill="none"
				stroke={canteenData.isCatastrophe ? '#ef4444' : 'var(--w-accent)'}
				stroke-width="2.4"
				stroke-linejoin="round"
			/>

			<!-- Подписи осей графика -->
			<text x={PLOT_X + 4} y={BASE_Y + 13} fill="var(--w-text-dim)" font-size="7.8">
				Одиночки (длинные)
			</text>
			<text x={PLOT_X + PLOT_W - 4} y={BASE_Y + 13} text-anchor="end" fill="var(--w-text-dim)" font-size="7.8">
				Банды (УФ / рентген) →
			</text>
			<text
				x={PLOT_X - 6}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="var(--w-text-dim)"
				font-size="8"
				transform="rotate(-90, {PLOT_X - 6}, {PLOT_Y + PLOT_H / 2})"
			>
				Доля из котла
			</text>

			<text
				x={PLOT_X + PLOT_W / 2}
				y="254"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8"
			>
				Красный пунктир: без талонов (ультрафиолетовый кошмар)
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if canteenData.isCatastrophe}
				<b>Ультрафиолетовый кошмар!</b> Талонный контроль почти отключён (<b>h → 0</b>): в столовую ломятся толпы бесконечно мелких и прожорливых «гамма-банд», и кривая потребления взмывает в бесконечность.
			{:else}
				<b>Как складывается «шляпа»:</b> слева малочисленные семьи получают пайки легко, но их самих немного (левый склон). В середине середняки съедают львиную долю запасов (вершина «шляпы»). Справа аппетиты огромных банд превышают возможности котла — охрана разворачивает их на входе, и график падает в ноль. Нажмите <b>«Синяя звезда»</b>, чтобы увидеть пир в тучный день!
			{/if}
		</div>
	</div>
</div>
