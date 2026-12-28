<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 250;

	const STAGE_X = 46;
	const STAGE_W = 496;
	const BASE_Y = 196;
	const MID_Y = 116;

	// 5 секундных интервалов с путями 1, 2, 3, 4, 5 м (сумма = 15 м)
	const STEPS = Array(1, 2, 3, 4, 5);

	const STAGES = Array(
		{
			id: 'line',
			label: '1. Отрезки в линию',
			desc: 'Одномерный мир: за каждую секунду самокат проезжает 1, 2, 3, 4 и 5 м (всего 15 м в одну нитку).'
		},
		{
			id: 'zigzag',
			label: '2. Гармошки по центру',
			desc: 'Складываем каждый отрезок «гармошкой» внутри своей секунды симметрично относительно оси.'
		},
		{
			id: 'aligned',
			label: '3. Выровнять по низу',
			desc: 'Опускаем все гармошки на нижнюю линию — их вершины сами выстраиваются в наклонный рост!'
		},
		{
			id: 'rects',
			label: '4. Обвести пунктиром',
			desc: 'Обводим каждую гармошку прямоугольником — одномерная длина превратилась в двумерный график скорости!'
		}
	);

	let stageIdx = $state(0);

	const activeStage = $derived(STAGES[stageIdx]);

	// Расчёт геометрии для каждого из 5 отрезков на текущем этапе
	const itemsGeom = $derived.by(() => {
		const res = Array();
		const unitLine = STAGE_W / 15; // масштаб для 1D-ленты (15 м = вся ширина)
		const slotW = STAGE_W / 5; // ширина 1 секунды на 2D-графике
		const unitH = 26; // масштаб высоты 1 м/с (5 м/с = 130 px)

		let accMeters = 0;

		for (let i = 0; i < STEPS.length; i += 1) {
			const len = STEPS[i];
			const color = i % 2 === 0 ? '#38bdf8' : 'var(--w-accent)';

			// Координаты в режиме 1D-ленты (горизонтальные отрезки подряд)
			const lineX1 = STAGE_X + accMeters * unitLine;
			const lineX2 = STAGE_X + (accMeters + len) * unitLine;
			const lineMidX = (lineX1 + lineX2) * 0.5;

			// Координаты слота на оси времени (i .. i+1 сек)
			const slotX = STAGE_X + i * slotW;
			const pad = 12;
			const innerW = slotW - pad * 2;
			const rectH = len * unitH;

			// Построение зигзага (гармошки) из 4 звеньев внутри слота
			const zLeft = slotX + pad;
			const zRight = slotX + slotW - pad;
			const zMid = slotX + slotW * 0.5;

			// Вертикальные границы гармошки: в режиме 'zigzag' по центру MID_Y, в 'aligned'/'rects' от BASE_Y вверх
			const yBottom = stageIdx === 1 ? MID_Y + rectH * 0.5 : BASE_Y;
			const yTop = stageIdx === 1 ? MID_Y - rectH * 0.5 : BASE_Y - rectH;

			const yStep = (yBottom - yTop) / 4;
			const p0 = `${zLeft.toFixed(1)},${yBottom.toFixed(1)}`;
			const p1 = `${zRight.toFixed(1)},${(yBottom - yStep).toFixed(1)}`;
			const p2 = `${zLeft.toFixed(1)},${(yBottom - yStep * 2).toFixed(1)}`;
			const p3 = `${zRight.toFixed(1)},${(yBottom - yStep * 3).toFixed(1)}`;
			const p4 = `${zLeft.toFixed(1)},${yTop.toFixed(1)}`;

			res.push({
				sec: i + 1,
				len,
				color,
				lineX1,
				lineX2,
				lineMidX,
				slotX,
				slotW,
				zLeft,
				innerW,
				yTop,
				yBottom,
				rectH,
				zigPoints: `${p0} ${p1} ${p2} ${p3} ${p4}`
			});

			accMeters += len;
		}

		return res;
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			{#each STAGES as st, idx}
				<button
					type="button"
					class="z-widget-btn"
					class:active={stageIdx === idx}
					onclick={() => (stageIdx = idx)}
				>
					{st.label}
				</button>
			{/each}
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Превращение одномерных отрезков пути в гармошки и прямоугольники графика скорости"
		>
			<!-- Заголовок этапа -->
			<text
				x={W / 2}
				y="20"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.8"
				font-weight="700"
			>
				{activeStage.label}
			</text>

			{#if stageIdx === 0}
				<!-- ЭТАП 1: ОДНОМЕРНАЯ ЛИНИЯ ОТРЕЗКОВ 1 + 2 + 3 + 4 + 5 = 15 м -->
				<line
					x1={STAGE_X}
					y1={MID_Y}
					x2={STAGE_X + STAGE_W}
					y2={MID_Y}
					stroke="var(--w-border-control)"
					stroke-width="1"
					stroke-dasharray="3,3"
				/>

				{#each itemsGeom as item}
					<line
						x1={item.lineX1 + 1.5}
						y1={MID_Y}
						x2={item.lineX2 - 1.5}
						y2={MID_Y}
						stroke={item.color}
						stroke-width="6"
						stroke-linecap="round"
					/>
					<!-- Засечки границ секунд -->
					<line
						x1={item.lineX2}
						y1={MID_Y - 12}
						x2={item.lineX2}
						y2={MID_Y + 12}
						stroke="var(--w-text-muted)"
						stroke-width="1.3"
					/>
					<text
						x={item.lineMidX}
						y={MID_Y - 16}
						text-anchor="middle"
						fill={item.color}
						font-size="9"
						font-weight="700"
					>
						{item.len} м
					</text>
					<text
						x={item.lineMidX}
						y={MID_Y + 24}
						text-anchor="middle"
						fill="var(--w-text-dim)"
						font-size="7.8"
					>
						{item.sec}-я с
					</text>
				{/each}

				<text
					x={W / 2}
					y="228"
					text-anchor="middle"
					fill="var(--w-text-muted)"
					font-size="8.4"
				>
					Общая длина нити: 1 + 2 + 3 + 4 + 5 = 15 м (время сжато в начале и растянуто в конце)
				</text>
			{:else}
				<!-- ЭТАПЫ 2, 3, 4: СЕТКА ВРЕМЕНИ И ДВУМЕРНАЯ КАРТИНА -->
				<!-- Ось симметрии для этапа 2 или нижняя ось для этапов 3-4 -->
				<line
					x1={STAGE_X}
					y1={stageIdx === 1 ? MID_Y : BASE_Y}
					x2={STAGE_X + STAGE_W}
					y2={stageIdx === 1 ? MID_Y : BASE_Y}
					stroke="var(--w-text-muted)"
					stroke-width="1.3"
					stroke-dasharray={stageIdx === 1 ? '4,3' : 'none'}
				/>

				<!-- Вертикальные границы секундных интервалов -->
				{#each itemsGeom as item, idx}
					<line
						x1={item.slotX}
						y1="38"
						x2={item.slotX}
						y2={BASE_Y + 6}
						stroke="var(--w-border-subtle)"
						stroke-width="1"
					/>
					{#if idx === 4}
						<line
							x1={item.slotX + item.slotW}
							y1="38"
							x2={item.slotX + item.slotW}
							y2={BASE_Y + 6}
							stroke="var(--w-border-subtle)"
							stroke-width="1"
						/>
					{/if}

					<!-- Подпись времени под осью -->
					<text
						x={item.slotX + item.slotW * 0.5}
						y={BASE_Y + 18}
						text-anchor="middle"
						fill="var(--w-text-dim)"
						font-size="8"
					>
						{item.sec}-я секунда
					</text>

					<!-- ЭТАП 4: ПУНКТИРНЫЕ ПРЯМОУГОЛЬНИКИ ВОКРУГ ГАРМОШЕК -->
					{#if stageIdx === 3}
						<rect
							x={item.zLeft - 3}
							y={item.yTop}
							width={item.innerW + 6}
							height={item.rectH}
							fill={item.color}
							fill-opacity="0.16"
							stroke={item.color}
							stroke-width="1.4"
							stroke-dasharray="4,2.5"
						/>
					{/if}

					<!-- ГАРМОШКА (ЗИГЗАГ ИЗ ОТРЕЗКА) -->
					<polyline
						points={item.zigPoints}
						fill="none"
						stroke={item.color}
						stroke-width="2.4"
						stroke-linejoin="round"
						stroke-linecap="round"
					/>

					<!-- Подпись высоты/длины -->
					<text
						x={item.slotX + item.slotW * 0.5}
						y={item.yTop - 6}
						text-anchor="middle"
						fill={item.color}
						font-size="8.4"
						font-weight="700"
					>
						{stageIdx === 3 ? `${item.len} м/с` : `${item.len} м`}
					</text>
				{/each}

				<!-- На этапе 3 и 4 показываем пунктирную линию роста вершин -->
				{#if stageIdx >= 2}
					<line
						x1={STAGE_X + 12}
						y1={BASE_Y - 26}
						x2={STAGE_X + STAGE_W - 12}
						y2={BASE_Y - 130}
						stroke="#22c55e"
						stroke-width="1.3"
						stroke-dasharray="3,3"
					/>
				{/if}

				<text
					x={W / 2}
					y="234"
					text-anchor="middle"
					fill="var(--w-text-muted)"
					font-size="8.4"
				>
					{stageIdx === 1
						? 'Каждый отрезок сложен внутри своей секунды симметрично по центру'
						: stageIdx === 2
							? 'Нижние края выровнены — вершины гармошек образовали наклонную линию!'
							: 'Пунктирные прямоугольники: площадь = 1 + 2 + 3 + 4 + 5 = 15 м'}
				</text>
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>От 1D к 2D:</b> {activeStage.desc}
		</div>
	</div>
</div>
