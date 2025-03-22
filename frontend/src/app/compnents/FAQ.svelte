<script>
  import Markdown from '@magidoc/plugin-svelte-marked';
  import SubmitForum from './constituent/SubmitForum.svelte';
  import ToggleViewButton from './constituent/ToggleViewButton.svelte';
  import A from './constituent/A.svelte';
  import ToggleButton from './constituent/ToggleButton.svelte';
  import { fade, fly, scale, slide } from 'svelte/transition';
  import { onMount } from 'svelte';
  let highlight = '0';
  function setParams(param) {
    let location = new URL(window.location);
    location.searchParams.set('highlight', param);
    highlight = param;

    let id = document.getElementById(`${param}`);
    id?.scrollIntoView({
      behavior: 'auto',
      block: 'center',
      inline: 'center',
    });
    window.history.pushState(null, '', location.toString());
  }

  function init() {
    let location = new URL(window.location);

    let place = location.searchParams.get('highlight');
    if (place) {
      highlight = place;
      let id = document.getElementById(`${place}`);
      id?.scrollIntoView({
        behavior: 'auto',
        block: 'center',
        inline: 'center',
      });
    }
  }
  addEventListener('popstate', (event) => {
    console.log('!!!');
    init();
  });

  addEventListener('navigate', (event) => {
    console.log('!!!');
    init();
  });
  onMount(() => {
    init();
  });
</script>

<div id="container">
  <div id="body">
    <div class={highlight == '1'} id="1">
      <ToggleViewButton>
        <p3 slot="title">Q: What is this? </p3>

        <button on:click={() => setParams('1')} class="bookmark">#</button>
        <br />
        <p3>Tea House Bets (THB) is:</p3>
        <ul start="1">
          <li>
            <strong>Esports</strong> Focused
            <ul start="1"><li>We currently support CS2 and League Of Legends</li></ul>
          </li>
          <li>
            <strong>Peer To Peer</strong>
            <ul start="1">
              <li>We collect commissions from bets placed, we are NOT the house</li>
              <li>You bet against your peers, not against the house</li>
              <li>We do not collect commission on winnings, or withdrawals</li>
            </ul>
          </li>
          <li>
            <strong>Cryptocurrency</strong> First We believe in the freedom of users to purchase
            gems without fear or tyranny of large proprietary credit card companies that control the
            flows of funds. We believe that cryptocurrency has reached a critical mass adoption that
            buying
            <strong>Gems</strong>
            with cryptocurrency is accessible to all
            <ul start="1">
              <li>Buy Gems with Paypal using Bitcoin</li>
              <li>Buy Gems with Cashapp using Bitcoin</li>
              <li>We currently only accept BTC, as it is the most accessible cryptocurrency</li>
            </ul>
          </li>
        </ul>
      </ToggleViewButton>
    </div>
    <div class={highlight == '2'} id="2">
      <ToggleViewButton>
        <p3 slot="title">Q: What are <strong>Gems</strong>?</p3>
        <button on:click={() => setParams('2')} class="bookmark">#</button>
        <ul start="1">
          <li>
            Gems are the currency used on THB. It is represented by this <icon>diamond</icon> icon
          </li>
          <li>
            They are equal to 517 <a href="https://www.investopedia.com/terms/s/satoshi.asp"
              >"Satoshi"</a
            >
          </li>
          <li>
            They are purchased by selecting the amount you wish to purchase, and sending the
            equivalent BTC to the address provided. The funds are automatically dispensed to your
            account
          </li>
        </ul>
      </ToggleViewButton>
    </div>
    <div class={highlight == '3'} id="3">
      <ToggleViewButton>
        <p3 slot="title">Q: Why do we use <strong>Gems</strong>?</p3>

        <button on:click={() => setParams('3')} class="bookmark">#</button>
        <ul start="1">
          <li>
            We use gems to be able to provide services to as many users as possible. Our business
            model allows us to serve as many users as possible
          </li>
          <li>
            In the future, it may be possible to purchase them using other cryptocurrencies. This
            would necessitate a non-direct currency based betting system.
          </li>
        </ul>
      </ToggleViewButton>
    </div>

    <div class={highlight == '4'} id="4">
      <ToggleViewButton>
        <p3 slot="title"
          >Q: What are "<strong>Individual</strong>" vs "<strong>Group Withdrawals</strong>"</p3
        >
        <button on:click={() => setParams('4')} class="bookmark">#</button>
        <ul start="1">
          <li>
            Due to the potential for "Dusting" attacks, wherein, users could abuse our withdrawal
            system, it is a necessity that each withdrawal event pays the fee from the amount
            withdrawn. We have two systems for this:
          </li>
          <li>
            Group Withdrawals
            <ul start="1">
              <li>
                Minimize fees, by spreading fees among multiple users. Fees are lower than sending
                BTC from your own wallet, even.
              </li>
              <li>
                They are less anonymous. All people who received funds can get the TXID, and see
                what address are getting what
              </li>
              <li>
                Its slower. The more people we spread fees between, the lower the fees.
                <ul start="1">
                  <li>
                    Thus, we send transactions out every second hour E.g 12 am, 2 am, 4 am. This
                    gives allows our system to have more requests, and lower fees even more
                  </li>
                </ul>
              </li>
            </ul>
          </li>
          <li>
            Individual Withdrawals <ul start="1">
              <li>
                Has higher fees, but not more than if you were just transferring it from your own
                wallet to someone else.
              </li>
              <li>Is more anonymous, only you can see what you're getting transferred.</li>
              <li>
                Its faster, you don't need to wait for any interval, it is transferred instantly.
                This is relatively standard for non-custodial wallets.
              </li>
            </ul>
          </li>
        </ul>
      </ToggleViewButton>
    </div>
    <div class={highlight == '5'} id="5">
      <ToggleViewButton>
        <p3 slot="title">Q: How do I purchase Gems?</p3>
        <button on:click={() => setParams('6')} class="bookmark">#</button>
        <ul start="1">
          <li>Purchasing Gems can be done on THB simply by doing the following:</li>
          <ul start="1">
            <li>1. Create an Account and Log Into THB</li>
            <li>2. Click on your name in the top right</li>
            <li>
              3. Click <strong>"Buy Gems" <icon>diamond</icon></strong> (The Green
              <icon style="color: var(--GreenTone1)">diamond</icon>)
            </li>
            <li>4. Enter amount of gems <icon>diamond</icon>you wish to buy</li>
            <li>
              6. Send the amount of bitcoin listed below, and some extra, to the address listed
              below. You will automatically get your gems <icon>diamond</icon>upon the payment being
              received
            </li>
          </ul>
        </ul>
      </ToggleViewButton>
    </div>
    <div class={highlight == '6'} id="6">
      <ToggleViewButton>
        <p3 slot="title">Q: How do I sell gems<icon>diamond</icon>?</p3>
        <button on:click={() => setParams('6')} class="bookmark">#</button>
        <ul start="1">
          <li>Selling Gems can be done on THB simply by doing the following:</li>
          <ul start="1">
            <li>1. Create an Account and Log Into THB</li>
            <li>
              2. You must be ID verified.<A href="UserInfo/?view=IDVerification"
                >Click here to go to the verification page</A
              >
            </li>
            <li>
              3. Click <strong>"Sell Gems"</strong> (The Red
              <icon style="color: red">diamond</icon>)
            </li>
            <li>
              4. Enter amount of gems you wish to sell, along with the address. Addresses are saved
              and named for ease of use if selected.
            </li>
          </ul>
        </ul>
      </ToggleViewButton>
    </div>
    <div class={highlight == '7'} id="7">
      <ToggleViewButton>
        <p3 slot="title">I'm new to cryptocurrency, how can I buy Bitcoin easily?</p3>
        <button on:click={() => setParams('7')} class="bookmark">#</button>
        <ul start="1">
          <li>
            Cryptocurrency has never been more accessible. In fact, it can easily be bought and sent
            on numerous easy to use, and widely adopted platforms. For the US:
            <ul>
              <li>Paypal</li>
              <ul>
                <li>
                  <a
                    href="https://www.paypal.com/us/cshelp/article/how-do-i-buy-cryptocurrency-on-paypal-help567"
                    >How do I buy cryptocurrency on PayPal?</a
                  >
                </li>
                <li>
                  <a
                    href="https://www.paypal.com/us/cshelp/article/how-do-i-transfer-my-crypto-help822"
                  >
                    How do I transfer my crypto?
                  </a>
                </li>
              </ul>

              <li>Cashapp</li>
              <ul>
                <li>
                  <a href="https://cash.app/help/3101-buying-bitcoin"> Buying Bitcoin </a>
                </li>
                <li>
                  <a href="https://cash.app/help/31021-sending-and-receiving-bitcoin">
                    Sending And Receiving Bitcoin
                  </a>
                </li>
              </ul>
            </ul>
          </li>
        </ul>
      </ToggleViewButton>
    </div>
    <div class={highlight == '8'} id="8">
      <ToggleViewButton>
        <p3 slot="title">What is a <strong>"prebet"</strong></p3>
        <button on:click={() => setParams('8')} class="bookmark">#</button>
        <ul start="1">
          <li>a "prebet" puts your bet on the fast-track.</li>
          <li>
            If your bet exceeds the amount of gems <icon>diamond</icon>, you are granted the option
            for a <strong>"prebet"</strong>.
          </li>
          <li>
            As soon as the deposit amount is retrieved, a bet is automatically made. This allows you
            to have peace of mind, that your bet will be placed.
          </li>
          <li>
            If the match expires before a payment is received then, the gems are simply made
            available in your account.
          </li>
        </ul>
      </ToggleViewButton>
    </div>
    <ToggleViewButton show={false}>
      <p3 slot="title">I have a question, but it wasn't answered here</p3>
      <div in:fly id="fourm">
        <SubmitForum title="FAQ CONTACT" />
      </div>
    </ToggleViewButton>
  </div>
</div>

<style>
  #container {
    width: 100vw;
    display: flex;
    justify-content: center;
    background-color: var(--BackTone0);
    padding-top: 2vw;
    padding-bottom: 10vw;
  }
  p3 {
    font-size: 25px;
  }
  #body {
    width: 90vw;
    overflow-y: scroll;
    text-align: left;
    color: var(--TextColor);
    font-size: 20px;
    height: 100%;
    padding-bottom: 10vh;
    padding-top: 2vh;
    padding-right: 2vh;
    line-height: 35px;
    display: flex;
    flex-direction: column;
    background-color: var(--BackTone1);
  }
  #fourm {
    width: 50%;
    margin-left: auto;
    margin-right: auto;

    margin-top: 50px;
  }
  .bookmark {
    line-height: 35px;
    text-decoration: underline;
    color: lightcoral;
    background-color: inherit;
    padding: 0px;
    margin: 0px;
    width: fit-content;
    height: fit-content;
    font-size: 40px;
    border: initial;
  }
  ul {
    background-color: var(--BackTone3);
    padding-right: 20%;
  }
  .true {
    background-color: var(--HighlightTone2);
    border: 1px solid lightcoral;
  }
</style>
