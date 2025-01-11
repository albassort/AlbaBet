<script>
  //TODO: STYLE SHEET WORKS UP TO 220%. MAKE 300% COMPLIANT

  import InputText from './constituant/InputText.svelte';
  import InputNumber from './constituant/InputNumber.svelte';
  import CheckBox from './constituant/CheckBox.svelte';
  import BTC from '@assets/btc.png';
  import InputTextCriteria from './constituant/InputTextCriteria.svelte';
  import { onMount } from 'svelte';
  import { fly, fade, scale } from 'svelte/transition';
  import zipcodes from 'zipcodes';
  import { lazy } from 'zod';
  console.log(zipcodes.lookup('11237'));
  function stringContainsInvalidCharacters(text) {
    const regex = /^[A-Za-z0-9-_]+$/;
    return regex.test(text);
  }
  function testForSpecialCharacter(text) {
    const regex = /[$&+,:;=?@#|'<>.^*()%!-]/;
    return regex.test(text);
  }
  function testForNumbers(text) {
    const regex = /[0-9]/;
    return regex.test(text);
  }
  function emailValidation(text) {
    const regex = /^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$/;
    return regex.test(text);
  }
  let criteriaUserName = {
    valid: false,
    options: [
      {
        text: 'Name must be between 3 and 24 characters!',
        result: false,
        func: (text) => {
          return text.length >= 2 && 36 > text.length;
        },
      },
      {
        text: 'Name must be unqiue!',
        result: false,
        func: (text) => {
          return text.length >= 2 && 36 > text.length;
        },
      },
      {
        text: 'Name must only contain ascii, A-Z, a-z, 0-9, -, and, _!',
        result: false,
        func: (text) => {
          stringContainsInvalidCharacters(text);
        },
      },
    ],
  };
  let criteriaDisplayName = {
    valid: false,
    options: [
      {
        text: 'Name must be between 3 and 24 characters!',
        result: false,
        func: (text) => {
          return text.length >= 2 && 36 > text.length;
        },
      },
      {
        text: 'Name must only contain ascii, A-Z, a-z, 0-9, -, and, _!',
        result: false,
        func: (text) => {
          stringContainsInvalidCharacters(text);
        },
      },
    ],
  };
  let criteriaPassword = {
    valid: false,
    options: [
      {
        text: 'Name must be between 8 and 36 characters!',
        result: false,
        func: (text) => {
          return text.length >= 9 && 36 > text.length;
        },
      },
      {
        text: 'Password must contain special characters: *, ^, &, +, etc',
        result: false,
        func: (text) => {
          return testForSpecialCharacter(text);
        },
      },
      {
        text: 'Password must contain numbers!',
        result: false,
        func: (text) => {
          return testForNumbers(text);
        },
      },
    ],
  };
  let emailCriteria = {
    valid: false,
    options: [
      {
        text: 'Email must be valid!',
        result: false,
        func: (text) => {
          return emailValidation(text);
        },
      },
    ],
  };

  let formData = {
    providePersonalInfo: false,
    zipcode: '',
    state: '',
    city: '',
    address: '',
  };
  let zipcode = '';
  let state = '';
  let city = '';
  function doZipStuff(zipcode) {
    if (zipcode.length >= 5) {
      let zipData = zipcodes.lookup(zipcode);
      if (zipData == undefined) {
        formData.city = 'invalid-zip';
        formData.state = 'invalid-zip';
      } else {
        formData.city = zipData.city;
        formData.state = zipData.state;
      }
    } else {
      formData.state = '';
      formData.city = '';
    }
  }

  $: doZipStuff(formData.zipcode);
</script>

<div id="container">
  <b>Signup With Email</b>
  <form id="submitty">
    <div class="horizontal">
      <div>
        <InputTextCriteria required={true} criteria={criteriaUserName} placeholder="Username" />
      </div>
      <div>
        <InputTextCriteria
          required={true}
          criteria={criteriaDisplayName}
          placeholder="Display Name"
        />
      </div>
    </div>
    <div class="horizontal">
      <div>
        <InputTextCriteria
          required={true}
          password={true}
          criteria={criteriaPassword}
          placeholder="Password"
        />
      </div>
      <div>
        <InputTextCriteria
          required={true}
          password={true}
          criteria={criteriaPassword}
          placeholder="Confirm Password"
        />
      </div>
    </div>

    <InputTextCriteria criteria={emailCriteria} placeholder="Email" />
  </form>

  <div class="mid-break" />
  <small>In order to withdrawal Gems, you must live within the United States.<p6> </p6></small>
  <br />
  <small>Would you like to provide your personal information now, or later?</small>
  <div class="horizontal-check">
    <CheckBox bind:checked={formData.providePersonalInfo} checkBoxLabel="Provide Info Now" />
  </div>
  {#if formData.providePersonalInfo}
    <div class="horizontal-three">
      <div>
        <InputText bind:text={formData.zipcode} placeholder="Zipcode" />
      </div>
      <div>
        <InputText bind:text={formData.city} disabled={true} placeholder="City" />
      </div>
      <div>
        <InputText bind:text={formData.state} disabled={true} placeholder="State" />
      </div>
    </div>
    <div style="margin-bottom: 0.5rem;">
      <InputText bind:text={formData.address} placeholder="Address" />
    </div>
    <div class="horizontal">
      <div>
        <InputText placeholder="First Name" />
      </div>
      <div>
        <InputText placeholder="Last Name" />
      </div>
    </div>
    <label>Date Of Birth</label>
    <input type="date" />
    <small>You msut be over 18 years old to use this service! </small>
    <div class="mid-break" />
  {/if}
  <div class="horizontal-check">
    <CheckBox checkBoxLabel="Recieve Email Notifications!" />

    <CheckBox checkBoxLabel="Agree to TOS!" />
  </div>
</div>

<style>
  #container {
    width: 20rem;
    margin-bottom: 2%;
    display: flex;
    flex-direction: column;
  }
  form {
    display: flex;
    flex-direction: column;
    gap: 9px;
  }
  .horizontal {
    margin-bottom: 0.5rem;

    display: flex;
    gap: 4px;
  }
  .horizontal-check {
    display: flex;
    gap: 4px;
    max-height: 15%;
    margin-bottom: 0.5rem;
    height: 2.5rem;
  }
  .horizontal * {
    width: 50%;
  }
  .horizontal-three {
    display: flex;
    gap: 4px;
    margin-bottom: 0.5rem;
  }
  .horizontal-three * {
    width: 33%;
  }
  .personal-info-input {
    display: flex;
    gap: 4px;
  }
</style>
