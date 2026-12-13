<script>
	import '#lib/styles/widget.scss';

	let mode = $state('floyd'); // 'floyd' | 'newton' | 'fraunhofer'
	let gas = $state('solar'); // 'solar' | 'sodium' | 'helium'

	// Вершины равносторонней призмы: верх (210, 48), левый низ (115, 212), правый низ (305, 212)
	// Левая грань: от (115, 212) до (210, 48), нормаль направлена влево-вверх
	// Правая грань: от (210, 48) до (305, 212), нормаль направлена вправо-вверх
	const entryX = 160;
	const entryY = 134;

	// Набор цветов для 6-полосного (Pink Floyd) и 7-полосного (Ньютон) спектров
	const colors6 = [
		{ name: 'Красный', color: '#ef4444', n: 1.512 },
		{ name: 'Оранжевый', color: '#f97316', n: 1.516 },
		{ name: 'Жёлтый', color: '#eab308', n: 1.520 },
		{ name: 'Зелёный', color: '#22c55e', n: 1.526 },
		{ name: 'Синий', color: '#3b82f6', n: 1.533 },
		{ name: 'Фиолетовый', color: '#a855f7', n: 1.540 }
	];

	const colors7 = [
		{ name: 'Красный', color: '#ef4444', n: 1.512 },
		{ name: 'Оранжевый', color: '#f97316', n: 1.516 },
		{ name: 'Жёлтый', color: '#eab308', n: 1.520 },
		{ name: 'Зелёный', color: '#22c55e', n: 1.525 },
		{ name: 'Голубой', color: '#38bdf8', n: 1.530 },
		{ name: 'Индиго (синий)', color: '#4f46e5', n: 1.535 },
		{ name: 'Фиолетовый', color: '#a855f7', n: 1.540 }
	];

	// Вычисление точной траектории луча через равностороннюю призму (угол при вершине 60°)
	const traceRealRay = (n, idx, total) => {
		// Угол падения на левую грань ~48°
		const theta1 = (48 * Math.PI) / 180;
		const theta2 = Math.asin(Math.sin(theta1) / n);
		// Угол преломлённого луча внутри стекла относительно горизонтали (вниз-вправо)
		const alphaIn = (30 * Math.PI) / 180 - theta2;

		// Пересечение с правой гранью: x - 210 = (y - 48) * tan(30°)
		const tan30 = Math.tan(Math.PI / 6);
		const tanAlpha = Math.tan(alphaIn);
		const dy = (210 - entryX + (entryY - 48) * tan30) / (1 - tan30 * tanAlpha);
		const x2 = entryX + dy;
		const y2 = entryY + dy * tanAlpha;

		// Угол падения на правую грань изнутри и выход по закону Снеллиуса
		const theta3 = Math.PI / 3 - theta2;
		const sinTheta4 = Math.min(0.98, n * Math.sin(theta3));
		const theta4 = Math.asin(sinTheta4);
		const alphaOut = theta4 - Math.PI / 6;

		// Выход на экран справа (x = 408)
		const x3 = 408;
		const y3 = y2 + (x3 - x2) * Math.tan(alphaOut);

		return {
			x2: x2.toFixed(1),
			y2: y2.toFixed(1),
			x3: x3.toFixed(1),
			y3: y3.toFixed(1),
			bandH: 76 / total,
			screenY: 66 + (idx * 76) / total
		};
	};

	// Траектории с художественной вольностью Pink Floyd (веер внутри, без излома на выходе)
	const traceFloydRay = (idx, total) => {
		const frac = idx / (total - 1);
		const y2 = 122 + frac * 34;
		const x2 = 210 + (y2 - 48) * Math.tan(Math.PI / 6);
		// Продолжение той же прямой до экрана x = 408
		const slope = (y2 - entryY) / (x2 - entryX);
		const x3 = 408;
		const y3 = entryY + (x3 - entryX) * slope;

		return {
			x2: x2.toFixed(1),
			y2: y2.toFixed(1),
			x3: x3.toFixed(1),
			y3: y3.toFixed(1),
			bandH: 76 / total,
			screenY: 66 + (idx * 76) / total
		};
	};

	const rays = $derived.by(() => {
		if (mode === 'floyd') {
			return colors6.map((c, i) => ({
				...c,
				...traceFloydRay(i, colors6.length)
			}));
		}
		return colors7.map((c, i) => ({
			...c,
			...traceRealRay(c.n, i, colors7.length)
		}));
	});

	// Фраунгоферовы линии поглощения на экране (координата Y от 66 до 142)
	const absorptionLines = $derived.by(() => {
		if (mode !== 'fraunhofer') return [];
		if (gas === 'solar') {
			return [
				{ y: 71, label: 'C (Hα)', w: 2.2 },
				{ y: 88, label: 'D₁,D₂ (Na)', w: 2.6 },
				{ y: 103, label: 'E (Fe)', w: 1.6 },
				{ y: 115, label: 'F (Hβ)', w: 2.0 },
				{ y: 129, label: 'G (Ca/Fe)', w: 2.4 },
				{ y: 138, label: 'H,K (Ca⁺)', w: 2.8 }
			];
		}
		if (gas === 'sodium') {
			return [
				{ y: 87.5, label: 'D₁ (589.6 нм)', w: 2.2 },
				{ y: 90.5, label: 'D₂ (589.0 нм)', w: 2.2 }
			];
		}
		return [
			{ y: 73, label: '667.8 нм', w: 1.8 },
			{ y: 89.5, label: 'D₃ (587.6 нм — открыт на Солнце!)', w: 2.6 },
			{ y: 112, label: '501.6 нм', w: 1.8 },
			{ y: 132, label: '447.1 нм', w: 2.0 }
		];
	});

	const footerInfo = $derived.by(() => {
		if (mode === 'floyd') {
			return {
				title: 'Обложка Pink Floyd (1973)',
				text: 'Художник Сторм Торгерсон выбросил индиго (осталось 6 полос) и нарушил закон Снеллиуса: на выходе из стекла лучи не меняют угол, а веер начинается слишком широко уже внутри призмы.'
			};
		}
		if (mode === 'newton') {
			return {
				title: 'Опыт Ньютона (1666) и закон Снеллиуса',
				text: 'Свет преломляется дважды — на входе и на выходе из стекла. Круглая дырочка в ставне даёт перекрывающиеся кружки, поэтому спектр выглядит гладким, а 7-й цвет (индиго) Ньютон добавил ради симметрии с 7 нотами октавы.'
			};
		}
		return {
			title: 'Спектроскоп Волластона и Фраунгофера (1802–1814)',
			text: 'Стоит заменить круглую дырочку на узкую бритвенную щель — и на гладкой радуге проявляются тёмные линии поглощения («штрихкод» атомов). По жёлтой линии D₃ в 1868 году гелий нашли на Солнце раньше, чем на Земле!'
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'floyd'}
				onclick={() => (mode = 'floyd')}
			>
				1. Обложка Pink Floyd
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'newton'}
				onclick={() => (mode = 'newton')}
			>
				2. Призма Ньютона (1666)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'fraunhofer'}
				onclick={() => (mode = 'fraunhofer')}
			>
				3. Щель Фраунгофера (1814)
			</button>
		</div>

		{#if mode === 'fraunhofer'}
			<div class="z-widget-group">
				<span class="z-widget-label">Спектр:</span>
				<button
					type="button"
					class="z-widget-btn"
					class:active={gas === 'solar'}
					onclick={() => (gas = 'solar')}
				>
					Солнце
				</button>
				<button
					type="button"
					class="z-widget-btn"
					class:active={gas === 'sodium'}
					onclick={() => (gas = 'sodium')}
				>
					Натрий
				</button>
				<button
					type="button"
					class="z-widget-btn"
					class:active={gas === 'helium'}
					onclick={() => (gas = 'helium')}
				>
					Гелий
				</button>
			</div>
		{/if}
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 245"
			aria-label="Сравнение призмы с обложки Pink Floyd, физической призмы Ньютона и спектроскопа Фраунгофера"
		>
			<!-- Ставня / диафрагма слева -->
			<rect x="44" y="36" width="8" height="108" rx="2" fill="var(--w-border-control)" />
			<rect x="44" y="154" width="8" height="62" rx="2" fill="var(--w-border-control)" />

			{#if mode === 'fraunhofer'}
				<!-- Узкая бритвенная щель -->
				<rect x="43" y="146" width="10" height="6" fill="var(--w-accent)" />
				<text x="48" y="28" text-anchor="middle" fill="var(--w-accent)" font-size="9" font-weight="600">
					Узкая щель
				</text>
			{:else}
				<!-- Круглое отверстие в ставне -->
				<circle cx="48" cy="149" r="5.5" fill="none" stroke="var(--w-text-muted)" stroke-width="1.5" />
				<text x="48" y="28" text-anchor="middle" fill="var(--w-text-muted)" font-size="9">
					Круглое отверстие
				</text>
			{/if}

			<!-- Входящий белый луч -->
			<line x1="12" y1="154" x2={entryX} y2={entryY} stroke="#ffffff" stroke-width="3.2" />
			<text x="96" y="133" text-anchor="middle" fill="var(--w-text-main)" font-size="9" transform="rotate(-8 96 133)">
				Белый свет
			</text>

			<!-- Лучи внутри призмы и после выхода -->
			{#each rays as r}
				<line
					x1={entryX}
					y1={entryY}
					x2={r.x2}
					y2={r.y2}
					stroke={r.color}
					stroke-width="2.2"
					opacity="0.88"
				/>
				<line
					x1={r.x2}
					y1={r.y2}
					x2={r.x3}
					y2={r.y3}
					stroke={r.color}
					stroke-width="3.4"
				/>
			{/each}

			<!-- Стеклянная призма -->
			<polygon
				points="210,48 115,212 305,212"
				fill="rgba(56, 189, 248, 0.10)"
				stroke="var(--w-text-main)"
				stroke-width="2.2"
			/>

			<!-- Метки о преломлении -->
			{#if mode === 'floyd'}
				<text x="296" y="116" fill="#fca5a5" font-size="8.8" font-weight="600">
					Нет второго преломления!
				</text>
				<line x1="292" y1="120" x2="264" y2="136" stroke="#fca5a5" stroke-width="1.2" stroke-dasharray="3 2" />
			{:else}
				<text x="294" y="102" fill="var(--w-accent-cold)" font-size="8.8">
					Второе преломление
				</text>
				<text x="294" y="113" fill="var(--w-accent-cold)" font-size="8.8">
					по закону Снеллиуса
				</text>
			{/if}

			<!-- Увеличенный экран-спектрограмма справа -->
			<text x="488" y="34" text-anchor="middle" fill="var(--w-text-main)" font-size="10" font-weight="600">
				{mode === 'floyd'
					? 'На обложке: 6 полос'
					: mode === 'newton'
						? 'У Ньютона: 7 полос'
						: 'Спектр со щелью'}
			</text>

			<!-- Подложка экрана -->
			<rect
				x="408"
				y="62"
				width="156"
				height="84"
				rx="5"
				fill="#0f0e0c"
				stroke="var(--w-border-control)"
				stroke-width="1.6"
			/>

			<!-- Цветные полосы на экране -->
			{#each rays as r}
				<rect
					x="412"
					y={r.screenY}
					width="148"
					height={r.bandH + 0.5}
					fill={r.color}
					opacity={mode === 'fraunhofer' ? '0.92' : '0.95'}
				/>
			{/each}

			<!-- Подпись про отсутствие индиго в режиме Pink Floyd -->
			{#if mode === 'floyd'}
				<text x="486" y="162" text-anchor="middle" fill="var(--w-text-muted)" font-size="8.8">
					Индиго выброшен дизайнером
				</text>
			{:else if mode === 'newton'}
				<text x="486" y="162" text-anchor="middle" fill="var(--w-accent-cold)" font-size="8.8">
					Добавлен индиго (7-й цвет)
				</text>
			{/if}

			<!-- Чёрные линии Фраунгофера -->
			{#each absorptionLines as line}
				<rect
					x="412"
					y={line.y}
					width="148"
					height={line.w}
					fill="#090807"
				/>
			{/each}

			<!-- Выноски с названиями линий Фраунгофера -->
			{#if mode === 'fraunhofer'}
				<text x="486" y="162" text-anchor="middle" fill="var(--w-accent)" font-size="8.8" font-weight="600">
					Чёрные линии поглощения («штрихкод»)
				</text>
				{#each absorptionLines as line, idx}
					<text
						x="486"
						y={178 + idx * 10.5}
						text-anchor="middle"
						fill="var(--w-text-body)"
						font-size="8.2"
					>
						{line.label}
					</text>
				{/each}
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{footerInfo.title}.</b> {footerInfo.text}
		</div>
	</div>
</div>
