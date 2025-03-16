<script>
  import { callAPIGet, sleep } from '@app/lib/consts';
  import { addToBetCache, betCache, cacheData } from '@app/lib/store';
  import { onDestroy, onMount } from 'svelte';

  import * as echarts from 'echarts';

  let sankeyOptions = {
    title: {},

    grid: {
      containLabel: false,
    },
    tooltip: {
      trigger: 'item',
      triggerOn: 'mousemove',
      axisPointer: {
        type: 'cross',
        label: {
          backgroundColor: '#6a7985',
        },
      },
    },
    series: [
      {
        type: 'sankey',
        //data: data.nodes,
        //links: data.links,
        emphasis: {
          focus: 'trajectory',
        },
        levels: [
          {
            depth: 0,
            itemStyle: {},
            lineStyle: {
              opacity: 0.6,
            },
          },
          {
            depth: 1,
            itemStyle: {},
            lineStyle: {
              opacity: 0.6,
            },
          },
          {
            depth: 2,
            itemStyle: {},
            lineStyle: {
              opacity: 0.6,
            },
          },
          {
            depth: 3,
            itemStyle: {},
            lineStyle: {
              color: 'source',
              opacity: 0.6,
            },
          },
        ],
        lineStyle: {
          curveness: 0.6,
        },
      },
    ],
  };

  let barOptions = {
    title: {
      text: '',
      padding: 10,
    },
    tooltip: {
      trigger: 'axis',
      axisPointer: {
        // Use axis to trigger tooltip
        type: 'shadow', // 'shadow' as default; can also be 'line' or 'shadow'
      },
    },
    legerd: {
      data: [],
    },
    grid: {
      left: 0,
      right: 0,
      bottom: 0,
      top: 0,
      containLabel: false,
    },
    xAxis: {
      type: 'value',
    },
    yAxis: {
      type: 'category',
      data: [],
    },
    series: [],
  };
  let sankeyChart;
  let stacked;
  let bar;
  let promoTotals = {};
  function unRollValues(a) {
    let total = 0;
    let i;
    let result = structuredClone(a);
    for (i = 0; i != a.length; i++) {
      let currentSum = structuredClone(a[i].sum);
      //console.log(a[i].sum, total);
      result[i].sum -= total;
      total = currentSum;
    }
    return result;
  }
  function roolSum(a) {
    let total = 0;
    let i;
    for (i = 0; i != a.length; i++) {
      let currentTotal = structuredClone(a[i].sum);
      a[i].sum += total;
      total += currentTotal;
    }
  }
  function quantize(a, b, minTime = null) {
    let result = {};
    let time = Math.floor(new Date().getTime()) / 1000;
    if (minTime != null) {
      result[minTime / 1000] = null;
    }

    result[time] = null;
    a.forEach((x) => {
      result[x.time] = null;
    });

    b.forEach((x) => {
      if (result[x.time] != null) {
        if (x.sum > result[x.time]) {
          result[x.time] = x.sum;
        }
      } else {
        result[x.time] = x.sum;
      }
    });

    let rollback = 0;
    let entires = Object.entries(result).toSorted((a, b) => parseInt(a[0]) - parseInt(b[0]));
    let i;
    for (i = 0; i != entires.length; i++) {
      entires[i][1] = entires[i][1] || rollback;
      rollback = entires[i][1];
      entires[i][0] = parseInt(entires[i][0]) * 1000;
    }
    return entires;
  }
  let mainData = [];
  async function main(dom) {
    let data = await getMainData();
    stacked = echarts.init(dom, 'dark');
    stacked.setOption(data);
  }
  async function getMainData(filter = null) {
    let stackedChart = {
      tooltip: {
        trigger: 'axis',
        axisPointer: {
          type: 'cross',
          label: {
            backgroundColor: '#6a7985',
          },
        },
      },
      legend: {
        data: [],
        top: 'center',
        top: 0,
      },
      grid: {
        bottom: 0,
        left: 0,
        right: 0,
        containLabel: true,
      },
      xAxis: [
        {
          type: 'time',
          boundaryGap: false,
        },
      ],
      yAxis: [
        {
          type: 'value',
        },
      ],
      series: [],
    };
    stackedChart.series.length = 0;

    let data = $cacheData.userInfo.influnecerData;
    let otherData = structuredClone(data);
    let unrolled = structuredClone(data);
    //console.log(data);
    unrolled = unRollValues(unrolled);
    // console.log(unrolled);
    if (filter != null) {
      unrolled = unrolled.filter((x) => x.time > filter / 1000);
      otherData = otherData.filter((x) => x.time > filter / 1000);
    }
    let output = Object.groupBy(unrolled, (val) => {
      return val.code;
    });
    // console.log(output);
    let template = {
      name: 'Direct',
      lineTension: 0,
      smooth: false,
      step: 'end',
      type: 'line',
      stack: 'Total',
      areaStyle: {},
      emphasis: {
        focus: 'series',
      },
    };

    Object.keys(output).forEach((x) => {
      stackedChart.legend.data.push(x);
      let cloned = structuredClone(template);
      let clonedData = structuredClone(otherData);
      roolSum(output[x]);
      console.log(output[x]);
      let quantized = quantize(clonedData, output[x], filter);
      cloned.name = x;
      cloned.data = quantized;
      stackedChart.series.push(cloned);

      console.log(quantized);
      promoTotals[x] = Math.floor(quantized[quantized.length - 1][1]);
    });

    stackedChart.xAxis.data = unrolled.map((x) => x.time * 1000);
    //console.log(output);
    //console.log(chartDom);

    return stackedChart;
  }
  async function doSankeyGraph(node) {
    // choice -> match -> code -> total
    //
    while (!$betCache) {
      await sleep(1);
    }
    sankeyOptions.series[0].data = [];
    sankeyOptions.series[0].links = [];
    let todo = $cacheData.userInfo.influnecerData;
    todo = unRollValues(todo);
    let output = Object.groupBy(todo, (val) => {
      return val.matchId;
    });

    let map = new Map();
    let map2 = {};
    let map3 = [];
    let labels = new Set();
    Object.entries(output).forEach(([x, y]) => {
      y.forEach(async (z) => {
        if (!(x in $betCache)) {
          let matchData = await callAPIGet(`matchbyid?matchid=${x}`);
          addToBetCache(matchData.body);
        }
        let team = $betCache[x].options[z.choiceIndex - 1];
        let value = z.sum;
        let object = {
          source: team,
          target: $betCache[x].title.split(' at ')[0],
          value: value,
        };

        labels.add(object.target);
        labels.add(object.source);

        let key = JSON.stringify([team, x]);

        if (map.has(key)) {
          let mapValue = map.get(key);
          mapValue.value += value;
          map.set(key, mapValue);
        } else {
          map.set(key, object);
        }
      });

      let byPromo = Object.groupBy(y, (val) => {
        return val.code;
      }); //onsole.log(byPromo);
      Object.entries(byPromo).forEach(async ([code, matches]) => {
        // console.log(matches);
        let sum = 0;
        matches?.forEach((x) => {
          sum += x.sum;
        });

        if (!(x in $betCache)) {
          let matchData = await callAPIGet(`matchbyid?matchid=${x}`);
          addToBetCache(matchData.body);
        }

        let object = {
          target: code,
          source: $betCache[x].title.split(' at ')[0],
          value: sum,
        };

        if (x in map2) {
          map2[x].push(object);
        } else {
          map2[x] = [object];
        }
      });
    });

    let byPromo = Object.groupBy(todo, (val) => {
      return val.code;
    });
    Object.entries(byPromo).forEach(([promo, matches]) => {
      let sum = 0;
      matches?.forEach((x) => {
        sum += x.sum;
      });
      let object = {
        target: 'Total',
        source: promo,
        value: sum,
      };
      labels.add(promo);
      map3.push(object);
    });

    let result = [...map.values(), ...Object.values(map2).flat(), ...map3];
    let data = Array.from(labels);
    data = data.map((x) => ({ name: x }));
    data.push({ name: 'Total' });
    sankeyOptions.series[0].data = data;
    sankeyOptions.series[0].links = result;
    sankeyChart = echarts.init(node, 'dark');
    sankeyChart.setOption(sankeyOptions);
  }
  let twentyFour = 0;
  let week = 0;
  let lifetime = 0;
  let oneWeekSeconds = 60 * 60 * 24 * 7 * 1000;
  let oneDaySeconds = 60 * 60 * 24 * 1000;
  function calculateStatistics() {
    let influnecerData = unRollValues($cacheData.userInfo.influnecerData);
    let now = new Date().getTime();
    let oneWeekAgo = now - oneWeekSeconds;
    let oneDayAgo = now - oneDaySeconds;

    let oneWeekArray = influnecerData.filter((x) => x.time * 1000 > oneWeekAgo);
    let oneDayArray = influnecerData.filter((x) => x.time * 1000 > oneDayAgo);

    oneDayArray.forEach((x) => {
      twentyFour += x.sum;
    });

    oneWeekArray.forEach((x) => {
      week += x.sum;
    });
    influnecerData.forEach((x) => {
      lifetime += x.sum;
    });
    lifetime = Math.floor(lifetime);
    week = Math.floor(week);
    twentyFour = Math.floor(twentyFour);
  }
  function barChart(node) {}

  async function doBarChar(node) {
    while (!$betCache) {
      await sleep(1);
    }
    let influnecerData = unRollValues($cacheData.userInfo.influnecerData);
    let codes = Array.from(new Set(influnecerData.map((x) => x.code)));
    let codeToIndex = {};
    let i = 0;

    codes.forEach((x) => {
      codeToIndex[x] = i;
      i++;
    });
    barOptions.yAxis.data = Array.from(codes);

    let groupedMatch = Object.groupBy(influnecerData, (val) => {
      return val.matchId;
    });
    console.log(groupedMatch);
    Object.keys(groupedMatch).forEach(async (matchId) => {
      let template = {
        name: 'Affiliate Ad',
        type: 'bar',
        stack: 'total',
        label: {
          show: true,
        },
        emphasis: {
          focus: 'series',
        },
      };
      console.log(matchId);
      if (!(matchId in $betCache)) {
        let matchData = await callAPIGet(`matchbyid?matchid=${matchId}`);
        addToBetCache(matchData.body);
      }

      let matches = groupedMatch[matchId];
      let match = $betCache[matchId];
      template.name = match.title.split(' at ')[0];
      let groupedPromo = Object.groupBy(matches, (val) => {
        return val.code;
      });
      let sum = 0;
      let sums = {};
      Object.keys(groupedPromo).forEach((promo) => {
        //console.log(promo);
        let sum = 0;
        groupedPromo[promo].forEach((x) => {
          sum += x.sum;
        });
        let code = codeToIndex[promo];
        if (code in sums) {
          sums[code] += sum;
        } else {
          sums[code] = sum;
        }
      });
      //console.log(sums);
      template.data = Object.entries(sums).map((x) => [Math.floor(x[1]), parseInt(x[0])]);
      barOptions.series.push(template);
      //console.log(template);
    });
    bar = echarts.init(node, 'dark');
    bar.setOption(barOptions);
  }
  onMount(async () => {
    calculateStatistics();
  });
  onDestroy(async () => {
    sankeyChart.clear();
    bar.clear();
    stacked.clear();
  });
  window.onresize = function () {
    //console.log('resize');
    sankeyChart.resize();
    bar.resize();
    stacked.resize();
  };
</script>

<div id="container">
  <div id="over-time-container">
    <h3 id="header" style="gird-area: header">Income by PromoCode over Time</h3>
    <div id="over-time">
      <div style="grid-area: chart; overflow:hidden; width: 100%;" id="time-left">
        <div id="buttons">
          <button
            on:click={async () => {
              let totalTime = new Date().getTime() - oneDaySeconds;
              let output = await getMainData(totalTime);
              stacked.setOption(output, true);
            }}>24 Hours</button
          >
          <button
            on:click={async () => {
              let totalTime = new Date().getTime() - oneWeekSeconds;
              let output = await getMainData(totalTime);
              stacked.setOption(output, true);
            }}>1 Week</button
          >
          <button
            on:click={async () => {
              let output = await getMainData();
              stacked.setOption(output, true);
            }}>Lifetime</button
          >
        </div>
        <div style="grid-area: area" id="area" use:main></div>
      </div>
      <div style="grid-area: sidebar" id="time-right">
        <div id="stat-wrapper">
          <div class="statistics">
            <h6>Income 24 hours</h6>
            <p2>
              {twentyFour}
            </p2>
          </div>
          <div class="statistics">
            <h6>Income 1 week</h6>
            <p2>
              {week}
            </p2>
          </div>
          <div class="statistics">
            <h6>Income 1 week</h6>
            <p2>
              {lifetime}
            </p2>
          </div>
        </div>
      </div>
    </div>
  </div>
  <div id="bottom-charts">
    <div id="chart-contaienr">
      <h3 style="margin: 0px">Promocode lifetime by match</h3>
      <div id="by-match" use:doBarChar></div>
    </div>
    <div id="chart-contaienr">
      <h3 style="margin: 0px">Flow from User To Promocode</h3>
      <div id="sankey" use:doSankeyGraph></div>
    </div>
  </div>
  <table>
    <thead>
      <tr>
        <th>PromoCode</th>
        <th>Num Of Users</th>
        <th>Total Gems</th>
        <th>Is Active</th>
        <th>Time Created</th>
      </tr>
    </thead>
    <tbody>
      {#if cacheData}
        {#each $cacheData.userInfo.promoCodeData as keyval, i}
          <tr>
            <td>{keyval.code}</td>
            <td>{keyval.numOfUsers}</td>
            <td>{promoTotals[keyval.code] || 0}</td>
            <td>{keyval.isActive}</td>
            <td>{keyval.time}</td>
          </tr>
        {/each}
      {/if}
    </tbody>
  </table>
  <p6>Need help? Feel free to contact me on Discord! My username is albassort</p6>
</div>

<style>
  #container {
    overflow: hidden;
    touch-action: none; /* Prevent touch-based scrolling */
    display: flex;
    flex-direction: column;
    justify-content: center;
    padding: 1%;
    gap: 50px;
    width: 100%;
    min-height: 100%;
    align-items: center;
    justify-content: center;
  }
  #upper {
    width: 70%;
    height: 100%;
    display: flex;
    flex-direction: column;
  }
  #buttons {
    grid-area: buttons;
    margin-bottom: 10px;
    display: flex;
    gap: 20px;
    justify-content: center;
  }
  #buttons * {
    width: 15%;
  }
  #lower {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 5%;
    width: 100%;
  }
  #lower {
    margin-top: 50px;
    margin-bottom: 50px;
  }
  .lower-text {
    font-size: 1.6vw;
  }
  .upper-text {
    margin: 0px;
    font-size: 0.9vw;
  }
  .stat {
    padding: 0px;
  }

  .statistics {
    display: flex;
    flex-direction: column;
    align-items: center;
    text-align: center;
    gap: 10px;
    border: 1px solid var(--HighlightTone1);
  }
  .statistics > p2 {
    font-size: 2vw;
  }

  .statistics > h6 {
    font-size: 1.1vw;
  }
  .statistics * {
    margin: 0px;
  }
  #top-chart {
    width: 100%;
  }
  #bottom-charts {
    display: grid;
    width: 100%;
    height: 70vh;
    grid-template-columns: 1fr 1fr;
    overflow: visible;
  }
  #over-time {
    width: 100%;
    height: 100%;
    display: contents;
  }
  #by-match {
    height: 100%;
  }
  table {
    border-collapse: collapse;
    width: 100%;
    margin-bottom: 10vw;
  }
  th {
    border: 1px solid var(--HighlightTone1) !important;
    margin: 0px;
    padding: 0px;
    text-align: left;
  }
  td {
    border-bottom: 1px solid var(--HighlightTone2) !important;
  }
  tr:nth-child(even) {
    background-color: var(--BackTone2);
  }
  #chart-contaienr {
    display: flex;
    flex-direction: column;
    width: 100%;
    height: 100%;
  }

  #chart-contaienr div {
    width: 100%;
    height: 100%;
  }
  #over-time-container {
    width: 70vw;
    height: 70vh;
    display: grid;
    grid-template-areas:
      'header header header header header header header header header header'
      'chart  chart  chart  chart  chart  chart  chart  chart sidebar sidebar'
      'chart  chart  chart  chart  chart  chart  chart  chart sidebar sidebar'
      'chart  chart  chart  chart  chart  chart  chart  chart sidebar sidebar'
      'chart  chart  chart  chart  chart  chart  chart  chart sidebar sidebar'
      'chart  chart  chart  chart  chart  chart  chart  chart sidebar sidebar'
      'chart  chart  chart  chart  chart  chart  chart  chart sidebar sidebar'
      'chart  chart  chart  chart  chart  chart  chart  chart sidebar sidebar'
      'chart  chart  chart  chart  chart  chart  chart  chart sidebar sidebar'
      'chart  chart  chart  chart  chart  chart  chart  chart sidebar sidebar';
    gap: 20px;
  }
  #over-time-container > * {
    width: 100%;
    height: 100%;
  }
  #time-left {
    width: 70%;
    height: 100%;
    display: grid;
    grid-template-areas:
      'buttons'
      'area'
      'area'
      'area'
      'area'
      'area'
      'area'
      'area'
      'area'
      'area'
      'area'
      'area'
      'area'
      'area'
      'area'
      'area';
  }
  #header {
    grid-area: header;
    margin: 0;
  }
  #stat-wrapper {
    grid-template-rows: repeat(3, 2fr);
    display: grid;
    gap: 20px;
  }
</style>
